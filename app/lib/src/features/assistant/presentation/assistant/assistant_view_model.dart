import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_question.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/assistant_undo.dart';
import 'package:cajui/src/features/assistant/application/book_delivery.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/local_answer.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_turn.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da conversa com o assistente (ADR-002).
///
/// A conversa da tela vive só aqui, na memória: fechar o app a esquece.
///
/// Toda pergunta vai ao servidor (ADR-021): é lá que o assistente vê o mês,
/// pensa e age. A pergunta só espera o livro subir quando há lançamento que
/// o servidor não tem ([BookDelivery]); a resposta aparece frase a frase, e
/// o que ele lançou desce para cá depois, sem segurar a conversa.
class AssistantViewModel extends Notifier<AssistantState> {
  AssistantTurn? _turn;

  /// A última pergunta, inteira, para [retry].
  AssistantQuestion? _last;

  /// O livro descendo depois de uma ação: o Desfazer espera por ele, porque
  /// só se cancela aqui o que já chegou aqui.
  Future<bool>? _refreshing;

  @override
  AssistantState build() {
    // Nasce com a conversa para já saber o que o servidor tem na primeira
    // pergunta.
    ref.watch(bookDeliveryProvider);
    return const AssistantTalking();
  }

  /// Pergunta [message]. Uma segunda pergunta só sai depois da primeira
  /// resposta, ou de [stop]. Com [byVoice], a pergunta foi falada, e a
  /// resposta volta falada (BL-135). Com [voiceTalk], veio da tela de
  /// conversa por voz, e a resposta vem curta, para o ouvido (BL-139); o
  /// ditado no campo continua com a resposta inteira, porque ali a pessoa
  /// está lendo. A resposta vem aos pedaços (BL-138): cada frase vai para a
  /// tela, para a voz e para [onPiece] assim que chega.
  Future<void> ask(
    String message, {
    bool byVoice = false,
    bool voiceTalk = false,
    String? proposalId,
    void Function(String piece)? onPiece,
  }) async {
    final text = message.trim();
    if (_talking.isWaiting || text.isEmpty) return;
    final question = AssistantQuestion(
      id: ref.read(newIdProvider)(),
      text: text,
      byVoice: byVoice,
      voiceTalk: voiceTalk,
      proposalId: proposalId,
    );
    await _send(question, onPiece);
  }

  /// Pergunta de novo a última pergunta, depois de uma falha: a mesma, com o
  /// mesmo identificador. Se a primeira chegou a lançar e só a resposta se
  /// perdeu, volta a resposta dela.
  Future<void> retry() async {
    final (current, last) = (_talking, _last);
    if (last == null || current.isWaiting || current.exchanges.isEmpty) return;
    state = current.withoutLast();
    await _send(last, null);
  }

  /// Para a resposta que está chegando: a tela solta na hora, a conexão é
  /// fechada e o servidor não segue adiante. O que ele já tinha gravado
  /// continua gravado, e o Desfazer aparece assim que ele responde o que
  /// foi. Sem resposta a caminho, não faz nada.
  Future<void> stop() async {
    final (current, turn) = (_talking, _turn);
    if (turn == null || !current.isWaiting) return;
    turn.stop();
    unawaited(ref.read(jujuTalkProvider.notifier).stop());
    final partial = current.partial;
    state = current.answered(
      turn.question.text,
      AssistantStopped(partial: partial),
    );
    if (!turn.wasSent) return;
    final actions = await ref
        .read(assistantGatewayProvider)
        .stop(turn.question.id);
    if (!ref.mounted) return;
    // Mesmo sem lista: um servidor que ainda não sabe parar pode ter
    // gravado algo, e o livro conta.
    unawaited(_refreshLater());
    if (actions.isEmpty) return;
    state = _talking.replacing(
      turn.index,
      AssistantStopped(partial: partial, actions: actions),
    );
  }

  /// Desfaz o que o assistente lançou: cancela aqui, e o cancelamento sobe
  /// na sequência (RN-208). Devolve `false` quando o lançamento ainda não
  /// desceu e não há como buscá-lo agora: nada foi desfeito.
  Future<bool> undo(AssistantActionDone action) async {
    await _refreshing;
    if (AssistantUndo.handles(action)) {
      final undo = ref.read(assistantUndoProvider);
      if (await undo(action)) return true;
      return await _refreshLater() && await undo(action);
    }
    if (!_hasEntry(action.id)) {
      final arrived = await _refreshLater();
      // Em dia com o servidor e ainda sem ele: já foi cancelado antes.
      if (!_hasEntry(action.id)) return arrived;
    }
    await ref
        .read(ledgerProvider.notifier)
        .cancel(action.id, reason: 'Desfeito na conversa com o assistente');
    // O abatimento de dívida volta inteiro: o dinheiro e o saldo (BL-117).
    final debtId = action.debtId;
    if (debtId != null) {
      await ref.read(debtsServiceProvider).revertLatest(debtId);
    }
    return true;
  }

  AssistantTalking get _talking => switch (state) {
    final AssistantTalking talking => talking,
  };

  Future<void> _send(
    AssistantQuestion question,
    void Function(String piece)? also,
  ) async {
    final turn = _begin(question);
    // Lido depois de [_begin], que cala a resposta anterior: é a vez da voz
    // em que esta pergunta saiu.
    final epoch = ref.read(jujuTalkProvider.notifier).epoch;
    if (_local(question) case final known?) return _show(turn, known, epoch);
    await ref.read(bookDeliveryProvider).deliver();
    if (turn.isStopped || !ref.mounted) return;
    turn.wasSent = true;
    final reply = await _askServer(turn, _stream(turn, epoch, also));
    if (turn.isStopped || !ref.mounted) return;
    if (reply case AssistantAnswered(:final actions) when actions.isNotEmpty) {
      unawaited(_refreshLater());
    }
    _show(turn, reply, epoch);
  }

  /// A resposta que o celular dá sozinho, quando a pergunta é das que ele
  /// sabe (RN-1177).
  AssistantReply? _local(AssistantQuestion question) {
    final text = LocalAnswer.of(
      question.text,
      ref.read(financesProvider),
      ref.read(todayProvider),
    );
    return text == null ? null : AssistantAnswered(text);
  }

  Future<AssistantReply> _askServer(AssistantTurn turn, _Stream stream) {
    final question = turn.question;
    return ref
        .read(assistantGatewayProvider)
        .ask(
          question.text,
          month: _month(),
          voice: question.voiceTalk,
          onPiece: stream.piece,
          onReset: stream.reset,
          requestId: question.id,
          proposalId: question.proposalId,
          cancel: turn.stopped,
        );
  }

  /// A pergunta sai: a nova cala a resposta anterior que ainda estava sendo
  /// lida, e a tela passa a esperar.
  AssistantTurn _begin(AssistantQuestion question) {
    final current = _talking;
    unawaited(ref.read(jujuTalkProvider.notifier).stop());
    state = current.asking(question.text);
    _last = question;
    return _turn = AssistantTurn(question, index: current.exchanges.length);
  }

  /// A resposta vai para a tela e, se for o caso, para a voz. A voz não
  /// segura a conversa: a resposta já está na tela.
  void _show(AssistantTurn turn, AssistantReply reply, int epoch) {
    state = _talking.answered(turn.question.text, reply);
    unawaited(
      ref
          .read(jujuTalkProvider.notifier)
          .answered(
            turn.index,
            reply,
            byVoice: turn.question.byVoice,
            epoch: epoch,
          ),
    );
  }

  /// A resposta aos pedaços: cada frase vai para a tela, para a voz e para
  /// quem perguntou; o aviso de recomeço volta a tela aos três pontos e faz
  /// a voz contar do zero.
  ///
  /// [epoch] é a vez da voz quando a pergunta saiu: se a Juju for calada no
  /// caminho, o que chegar depois não fala mais.
  _Stream _stream(
    AssistantTurn turn,
    int epoch,
    void Function(String piece)? also,
  ) {
    final talk = ref.read(jujuTalkProvider.notifier);
    final byVoice = turn.question.byVoice;
    return (
      piece: (piece) {
        if (turn.isStopped || !ref.mounted) return;
        state = _talking.arriving(_joined(_talking.partial, piece));
        unawaited(
          talk.piece(turn.index, piece, byVoice: byVoice, epoch: epoch),
        );
        also?.call(piece);
      },
      reset: () {
        if (turn.isStopped || !ref.mounted) return;
        state = _talking.arriving('');
        talk.forget(turn.index, epoch: epoch);
      },
    );
  }

  /// Item de lista entra na linha de baixo, como virá na resposta inteira.
  static String _joined(String shown, String piece) {
    if (shown.isEmpty) return piece;
    return '$shown${SpokenText.startsList(piece) ? '\n' : ' '}$piece';
  }

  bool _hasEntry(String id) =>
      ref.read(ledgerProvider).value?.entryOf(id) != null;

  Future<bool> _refreshLater() => _refreshing = _refreshLedger();

  /// O que o assistente gravou no servidor chega aqui: no celular, pela
  /// descida, na mesma fila da sincronização que acontece sozinha; na
  /// consulta pela web, relendo o livro, que é o do servidor, no lugar.
  /// Diz se o livro ficou em dia.
  Future<bool> _refreshLedger() async {
    final ledger = ref.read(ledgerProvider.notifier);
    if (!ref.read(ledgerUplinkProvider).isPaired) {
      await ledger.reload();
      return true;
    }
    final book = ref.read(ledgerProvider).value;
    return book != null && await ledger.quietSync.request(book);
  }

  /// Os números do mês como o Início mostra, feitos pelo domínio: vão junto
  /// da pergunta para a Juju não dizer outro saldo (15/10/2026).
  MonthFigures? _month() {
    final finances = ref.read(financesProvider);
    if (finances == null) return null;
    return MonthFigures.of(finances, ref.read(todayProvider));
  }
}

/// A conversa em curso.
final assistantProvider = NotifierProvider<AssistantViewModel, AssistantState>(
  AssistantViewModel.new,
);

/// O que fazer com cada frase que chega, e quando a resposta recomeça.
typedef _Stream = ({void Function(String) piece, void Function() reset});
