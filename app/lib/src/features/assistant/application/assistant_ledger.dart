import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_undo.dart';
import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O livro deste aparelho depois de a Juju gravar no servidor: buscar o que
/// ela fez e desfazer.
class AssistantLedger {
  /// Cria o caso de uso sobre os providers de [ref].
  new(this.ref);

  /// De onde saem o livro e os casos de uso.
  final Ref ref;

  /// O livro descendo depois de uma ação: o Desfazer espera por ele, porque
  /// só se cancela aqui o que já chegou aqui.
  Future<bool>? _refreshing;

  /// Desfaz o que o assistente lançou: cancela aqui, e o cancelamento sobe
  /// na sequência (RN-208). Devolve `false` quando o lançamento ainda não
  /// desceu e não há como buscá-lo agora: nada foi desfeito.
  Future<bool> undo(AssistantActionDone action) async {
    await _refreshing;
    if (AssistantUndo.handles(action)) {
      final undo = ref.read(assistantUndoProvider);
      if (await undo(action)) return true;
      return await refresh() && await undo(action);
    }
    if (!_hasEntry(action.id)) {
      final arrived = await refresh();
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

  /// O que o assistente gravou no servidor chega aqui: no celular, pela
  /// descida, na mesma fila da sincronização que acontece sozinha; na
  /// consulta pela web, relendo o livro, que é o do servidor, no lugar.
  /// Diz se o livro ficou em dia.
  Future<bool> refresh() => _refreshing = _refresh();

  Future<bool> _refresh() async {
    final ledger = ref.read(ledgerProvider.notifier);
    if (!ref.read(ledgerUplinkProvider).isPaired) {
      await ledger.reload();
      return true;
    }
    final book = ref.read(ledgerProvider).value;
    return book != null && await ledger.quietSync.request(book);
  }

  bool _hasEntry(String id) =>
      ref.read(ledgerProvider).value?.entryOf(id) != null;
}

/// O livro depois do que a Juju fez.
final assistantLedgerProvider = Provider<AssistantLedger>(AssistantLedger.new);
