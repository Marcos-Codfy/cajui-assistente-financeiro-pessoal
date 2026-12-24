import 'package:cajui/src/core/feedback/undo_controller.dart';
import 'package:cajui/src/features/budget/application/income_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Caiu": o salário esperado vira dinheiro na conta, com Desfazer
/// (RN-1138).
class SalaryActions {
  /// Cria as ações sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o relógio, o gerador de identificador e a renda.
  final Ref ref;

  /// Registra que [salary] caiu hoje, no valor esperado.
  Future<void> arrived(SalaryOfMonth salary) async {
    final income = ref.read(incomeServiceProvider);
    final undo = ref.read(undoProvider.notifier);
    final id = ref.read(newIdProvider)();
    await income.receiveIncome(
      id: id,
      tender: salary.source.tender,
      amount: salary.source.expectedAmount,
      receivedOn: ref.read(clockProvider).today(),
      salaryId: salary.source.id,
    );
    undo.offer(
      '${salary.source.name}: caiu na conta',
      () => income.cancelIncome(id),
    );
  }

  /// Tira a entrada de [salary]: ele volta a ser esperado.
  Future<void> undo(SalaryOfMonth salary) async {
    final receipt = salary.receipt;
    if (receipt == null) return;
    await ref.read(incomeServiceProvider).cancelIncome(receipt.id);
  }
}

/// As ações sobre um salário do mês.
final salaryActionsProvider = Provider<SalaryActions>(SalaryActions.new);
