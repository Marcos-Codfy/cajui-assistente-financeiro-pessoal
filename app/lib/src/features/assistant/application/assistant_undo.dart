import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/coach/application/coach_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/registry_service.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Desfaz o que a Juju gravou e que não é lançamento: a fatura paga, o
/// dinheiro guardado na meta e a anotação.
class AssistantUndo {
  /// Cria o caso de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o livro e os casos de uso.
  final Ref ref;

  /// Se [action] se desfaz por aqui.
  static bool handles(AssistantActionDone action) =>
      action.retired != null ||
      const {'settled', 'saved', 'note'}.contains(action.kind);

  /// Desfaz [action]; `false` quando ela ainda não chegou a este celular.
  Future<bool> call(AssistantActionDone action) => switch (action.kind) {
    'saved' => ref.read(coachServiceProvider).undoDeposit(action.id),
    'note' => ref.read(coachServiceProvider).closeNote(action.id),
    _ when action.retired != null => _putBack(action.id, action.retired!),
    _ => _reopenStatement(action.id),
  };

  /// O que foi cadastrado sai, e o que foi apagado volta.
  Future<bool> _putBack(
    String id,
    ({RetiredKind kind, bool wasRemoved}) item,
  ) async {
    final registry = ref.read(registryServiceProvider);
    await (item.wasRemoved
        ? registry.restore(item.kind, id)
        : registry.retire(item.kind, id));
    return true;
  }

  Future<bool> _reopenStatement(String id) async {
    final undone = await ref
        .read(ledgerProvider.notifier)
        .appendFrom(
          (book) => book.money.settlements.any((paid) => paid.id == id)
              ? MoneyFactKept(SettlementUndone(id))
              : null,
        );
    return undone != null;
  }
}

/// Desfazer o que não é lançamento.
final assistantUndoProvider = Provider<AssistantUndo>(AssistantUndo.new);
