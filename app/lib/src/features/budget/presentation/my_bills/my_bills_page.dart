import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/my_bills_state.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/my_bills_view_model.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/widgets/my_bills_rows.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Minhas contas", como a aba da planilha: o que entra — um salário por
/// pessoa, o vale, o extra do mês —, o que sai todo mês em cada grupo, as
/// parcelas que vêm das dívidas e o dízimo.
///
/// Cada mudança é salva na hora: não há botão de salvar para esquecer.
class MyBillsPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final back = context.back;
    return switch (ref.watch(myBillsViewModelProvider)) {
      MyBillsLoading() => CajuiScreen(
        title: 'Minhas contas',
        onBack: back,
        children: const [CajuiSkeleton(height: 240)],
      ),
      final MyBillsReady ready => CajuiScreen(
        title: 'Minhas contas',
        overline: 'Só mexa no que mudou: o resto o app calcula',
        onBack: back,
        // A rolagem em profundidade e a entrada de câmera (ADR-028).
        depth: true,
        cinematic: true,
        children: _rows(context, ref, ready).all(),
      ),
    };
  }

  MyBillsRows _rows(BuildContext context, WidgetRef ref, MyBillsReady ready) {
    final coordinator = context.coordinator(budgetCoordinatorProvider);
    return MyBillsRows(
      plan: ready.plan,
      categories: ready.categories,
      debts: ready.debts,
      readOnly: ready.readOnly,
      titheTitle: ready.titheTitle,
      onLine: (group, line) => coordinator.openBillLine(group, line: line),
      onSalary: (salary) => coordinator.openSalary(salary: salary),
      onVoucher: () => _voucher(coordinator, ref, ready.plan.voucher.cents),
      onExtra: coordinator.openIncome,
      onTithe: coordinator.openTithe,
    );
  }

  /// O vale que entra por mês: um valor só, na tela de valor de sempre.
  static Future<void> _voucher(
    BudgetCoordinator coordinator,
    WidgetRef ref,
    int currentCents,
  ) async {
    final viewModel = ref.read(myBillsViewModelProvider.notifier);
    final cents = await coordinator.askAmount(
      title: 'Vale alimentação',
      label: 'Quanto entra por mês',
      explanation:
          'O vale não é dinheiro: só compra comida. Ele paga o mercado até '
          'o que entra por mês.',
      initialCents: currentCents,
    );
    if (cents == null) return;
    await viewModel.setVoucher(cents);
  }
}
