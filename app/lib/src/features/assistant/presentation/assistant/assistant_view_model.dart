import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_forms.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_knowledge.dart';
import 'package:cajui/src/features/assistant/application/assistant_ledger.dart';
import 'package:cajui/src/features/assistant/application/assistant_question.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/book_delivery.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_settings.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_turn.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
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
    _catchUp();
    if (actions.isEmpty) return;
    state = _talking.replacing(
      turn.index,
      AssistantStopped(partial: partial, actions: actions),
    );
  }

  /// Desfaz [action]; `false` quando nada foi desfeito.
  Future<bool> undo(AssistantActionDone action) =>
      ref.read(assistantLedgerProvider).undo(action);

  /// Preenche [values] na ficha [proposalId] da resposta [index]. A ficha se
  /// refaz no lugar, sem virar uma pergunta nova na conversa (RN-1202).
  Future<void> fill(
    int index,
    String proposalId,
    Map<String, Object> values, {
    bool byVoice = false,
  }) => _touch(
    index,
    proposalId,
    (forms, reply) => forms.fill(reply, proposalId, values),
    byVoice: byVoice,
  );

  /// Responde [answer] à ficha [proposalId] da resposta [index], ou ao
  /// conjunto inteiro. O que foi guardado fica ali mesmo, com o Desfazer.
  /// Diz se algo foi gravado.
  Future<bool> settle(
    int index,
    String proposalId,
    String answer, {
    bool byVoice = false,
  }) => _touch(
    index,
    proposalId,
    (forms, reply) => forms.settle(reply, proposalId, answer),
    byVoice: byVoice,
  );

  /// Um toque por vez: enquanto um está a caminho, os outros não saem.
  Future<bool> _touch(
    int index,
    String id,
    Future<AssistantAnswered> Function(AssistantForms, AssistantAnswered)
    send, {
    required bool byVoice,
  }) async {
    final (_, before) = _talking.exchanges[index];
    if (before is! AssistantAnswered || before.busyId != null) return false;
    state = _talking.replacing(index, before.waiting(id));
    final after = await send(ref.read(assistantFormsProvider), before);
    if (!ref.mounted) return false;
    final hasWritten = after.actions.length > before.actions.length;
    if (hasWritten) _catchUp();
    state = _talking.replacing(index, after);
    if (after.problem == null) {
      final talk = ref.read(jujuTalkProvider.notifier);
      unawaited(talk.answered(index, after, byVoice: byVoice));
    }
    return hasWritten;
  }

  void _catchUp() => unawaited(ref.read(assistantLedgerProvider).refresh());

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
    final known = ref
        .read(assistantKnowledgeProvider)
        .answer(question.text, aloud: question.voiceTalk || question.byVoice);
    if (known != null) return _show(turn, known, epoch);
    await ref.read(bookDeliveryProvider).deliver();
    if (turn.isStopped || !ref.mounted) return;
    turn.wasSent = true;
    final reply = await _askServer(turn, _stream(turn, epoch, also));
    if (turn.isStopped || !ref.mounted) return;
    if (reply case AssistantAnswered(:final actions) when actions.isNotEmpty) {
      _catchUp();
    }
    _show(turn, _applied(reply), epoch);
  }

  /// Os ajustes pedidos mudam quando a resposta chega, uma vez só, e a
  /// resposta guarda o valor de antes para o Desfazer (RN-1206).
  AssistantReply _applied(AssistantReply reply) {
    if (reply is! AssistantAnswered) return reply;
    final wanted = reply.pieces.whereType<SettingPiece>();
    if (wanted.isEmpty) return reply;
    final settings = ref.read(jujuSettingsProvider);
    return reply.changing([
      for (final piece in wanted) settings.change(piece.setting, piece.value),
    ]);
  }

  Future<AssistantReply> _askServer(AssistantTurn turn, _Stream stream) {
    final question = turn.question;
    return ref
        .read(assistantGatewayProvider)
        .ask(
          question.text,
          month: ref.read(assistantKnowledgeProvider).month(),
          voice: question.voiceTalk,
          onPiece: stream.piece,
          onReset: stream.reset,
          requestId: question.id,
          proposalId: question.proposalId,
          cancel: turn.stopped,
          // O ditado do campo usa o modelo do chat, que é o que a tela mostra.
          mode: ref.read(
            jujuModeProvider(
              question.voiceTalk ? JujuChannel.voice : JujuChannel.chat,
            ),
          ),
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
}

/// A conversa em curso.
final assistantProvider = NotifierProvider<AssistantViewModel, AssistantState>(
  AssistantViewModel.new,
);

/// O que fazer com cada frase que chega, e quando a resposta recomeça.
typedef _Stream = ({void Function(String) piece, void Function() reset});
