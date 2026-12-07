import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da conversa com o assistente (ADR-002).
///
/// A conversa da tela vive só aqui, na memória: fechar o app a esquece.
///
/// Toda pergunta vai ao servidor (ADR-021): é lá que o assistente vê o mês,
/// pensa e age. Antes de perguntar, o livro sobe, para a resposta sair dos
/// números de agora; depois de uma resposta em que ele lançou ou cancelou,
/// o livro desce, para o que ele fez aparecer aqui — e dar para desfazer.
class AssistantViewModel extends Notifier<AssistantState> {
  @override
  AssistantState build() => const AssistantTalking();

  /// Pergunta [message]. Enquanto a resposta não chega, a tela espera: uma
  /// segunda pergunta só depois da primeira resposta. Com [byVoice], a
  /// pergunta foi falada, e a resposta volta falada (BL-135). Com
  /// [voiceTalk], veio da tela de conversa por voz, e a resposta vem curta,
  /// para o ouvido (BL-139); o ditado no campo continua com a resposta
  /// inteira, porque ali a pessoa está lendo. Na conversa por voz a
  /// resposta também vem aos pedaços (BL-138): cada frase vai para a voz e
  /// para [onPiece] assim que chega.
  Future<void> ask(
    String message, {
    bool byVoice = false,
    bool voiceTalk = false,
    void Function(String piece)? onPiece,
  }) async {
    final current = state;
    final question = message.trim();
    final idle = current is AssistantTalking && !current.isWaiting;
    if (!idle || question.isEmpty) return;
    await _begin(current, question);
    final epoch = ref.read(jujuTalkProvider.notifier).epoch;
    final stream = voiceTalk
        ? _stream((current.exchanges.length, epoch), byVoice, onPiece)
        : null;
    final reply = await ref
        .read(assistantGatewayProvider)
        .ask(
          question,
          month: _month(),
          voice: voiceTalk,
          onPiece: stream?.piece,
          onReset: stream?.reset,
        );
    if (reply case AssistantAnswered(:final actions) when actions.isNotEmpty) {
      await _refreshLedger();
    }
    _show(current.answered(question, reply), reply, (byVoice, epoch));
  }

  /// A resposta vai para a tela e, se for o caso, para a voz. A voz não
  /// segura a conversa: a resposta já está na tela.
  void _show(
    AssistantTalking answered,
    AssistantReply reply,
    (bool, int) voice,
  ) {
    state = answered;
    final (byVoice, epoch) = voice;
    unawaited(
      ref
          .read(jujuTalkProvider.notifier)
          .answered(
            answered.exchanges.length - 1,
            reply,
            byVoice: byVoice,
            epoch: epoch,
          ),
    );
  }

  /// Espera a pergunta que está a caminho terminar; sem nenhuma, volta na
  /// hora.
  Future<void> idle() async {
    bool busy() => switch (state) {
      AssistantTalking(:final isWaiting) => isWaiting,
    };
    if (!busy()) return;
    final done = Completer<void>();
    final stopWatching = listenSelf((_, _) {
      if (!busy() && !done.isCompleted) done.complete();
    });
    await done.future;
    stopWatching();
  }

  /// A pergunta sai: a nova cala a resposta anterior que ainda estava sendo
  /// lida, a tela passa a esperar, e o livro sobe o que falta.
  Future<void> _begin(AssistantTalking current, String question) async {
    unawaited(ref.read(jujuTalkProvider.notifier).stop());
    state = current.asking(question);
    await _syncLedger();
  }

  /// A resposta aos pedaços: cada frase vai para a voz e para quem
  /// perguntou; o aviso de recomeço, para a voz contar do zero.
  ///
  /// [at] é a resposta e a vez da voz quando a pergunta saiu: se a Juju for
  /// calada no caminho, o que chegar depois não fala mais.
  ({void Function(String) piece, void Function() reset}) _stream(
    (int, int) at,
    bool byVoice,
    void Function(String piece)? also,
  ) {
    final (index, epoch) = at;
    final talk = ref.read(jujuTalkProvider.notifier);
    return (
      piece: (piece) {
        unawaited(talk.piece(index, piece, byVoice: byVoice, epoch: epoch));
        also?.call(piece);
      },
      reset: () => talk.forget(index, epoch: epoch),
    );
  }

  /// O que o assistente gravou no servidor chega aqui: no celular, pela
  /// descida; na consulta pela web, relendo o livro, que é o do servidor —
  /// no lugar, sem voltar ao "carregando".
  Future<void> _refreshLedger() async {
    if (ref.read(ledgerUplinkProvider).isPaired) {
      await _syncLedger();
      return;
    }
    await ref.read(ledgerProvider.notifier).reload();
  }

  /// Sobe o que falta e traz o que o servidor tem, na mesma fila da
  /// sincronização que acontece sozinha: duas ao mesmo tempo mandariam o
  /// mesmo lançamento duas vezes. Falha aqui não interrompe a pergunta: o
  /// assistente responde com o que o servidor já tinha.
  Future<void> _syncLedger() async {
    final book = ref.read(ledgerProvider).value;
    if (book == null) return;
    await ref.read(ledgerProvider.notifier).quietSync.request(book);
  }

  /// Desfaz o que o assistente lançou: cancela aqui, e o cancelamento sobe
  /// na sequência (RN-208). O lançamento já desceu com a resposta.
  Future<void> undo(AssistantActionDone action) async {
    await ref
        .read(ledgerProvider.notifier)
        .cancel(action.id, reason: 'Desfeito na conversa com o assistente');
    // O abatimento de dívida volta inteiro: o dinheiro e o saldo (BL-117).
    final debtId = action.debtId;
    if (debtId != null) {
      await ref.read(debtsServiceProvider).revertLatest(debtId);
    }
  }

  /// Pergunta de novo a última pergunta, depois de uma falha.
  Future<void> retry() async {
    final current = state;
    if (current is! AssistantTalking || current.exchanges.isEmpty) return;
    final (question, _) = current.exchanges.last;
    state = current.withoutLast();
    await ask(question);
  }

  /// Os números do mês como o Início mostra, feitos pelo domínio: vão junto
  /// da pergunta para a Juju não dizer outra sobra (15/10/2026).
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
