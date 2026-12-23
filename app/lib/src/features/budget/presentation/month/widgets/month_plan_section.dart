import 'package:cajui/src/core/appearance/block_badge.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O previsto ao lado do gasto, por categoria. O previsto nunca é somado ao
/// que aconteceu (RN-1138): vem em palavras, embaixo do nome.
class MonthPlanSection extends StatelessWidget {
  /// Cria a comparação de [month].
  const new({required this.month, super.key});

  /// O mês, com as contas já feitas pelo domínio.
  final MonthReady month;

  static const List<(Block, String)> _blocks = [
    (Block.fixed, 'Contas fixas'),
    (Block.subscription, 'Assinaturas'),
    (Block.variable, 'Gastos do dia a dia'),
    (Block.debt, 'Dívidas'),
  ];

  @override
  Widget build(BuildContext context) {
    final budget = month.budget;
    return CajuiDisclosure(
      title: 'Previsto e gasto por categoria',
      children: [
        _row('Renda prevista', budget.cashIncome, subtitle: month.cashSubtitle),
        if (budget.voucher.isPositive)
          _row(
            'Vale alimentação',
            budget.voucher,
            subtitle: 'Não é dinheiro: só compra comida',
          ),
        for (final (block, title) in _blocks) ..._group(context, title, block),
        if (budget.tithe.isPositive)
          _row(
            'Dízimo',
            budget.tithe,
            subtitle: 'previsto sobre a renda do mês',
          ),
      ],
    );
  }

  static String _brl(Money amount) => BrlFormatter.format(amount.cents);

  static Widget _row(
    String title,
    Money amount, {
    String? subtitle,
    Block? block,
  }) => CajuiListRow(
    leading: block == null ? null : BlockBadge(block),
    title: title,
    subtitle: subtitle,
    trailing: CajuiAmountText(amount.cents),
  );

  /// O gasto do grupo e, embaixo, cada categoria, que leva aos lançamentos.
  List<Widget> _group(BuildContext context, String title, Block block) => [
    _row(
      title,
      month.budget.spentOf(block),
      subtitle: 'previsto ${_brl(month.budget.plannedOf(block))}',
      block: block,
    ),
    for (final item in month.budget.itemsOf(block))
      Padding(
        // Recuada, e sem caixa à esquerda: a categoria é parte do grupo de
        // cima, e não um item com ícone próprio.
        padding: const EdgeInsets.only(left: CajuiSpacing.lg),
        child: _category(context, item),
      ),
  ];

  Widget _category(BuildContext context, BudgetItem item) {
    final name = month.categories[item.categoryId]?.name ?? 'Outra';
    return CajuiListRow(
      title: name,
      subtitle: _against(item),
      trailing: CajuiAmountText(item.spent.cents),
      semanticLabel: '$name, ver os lançamentos',
      onPressed: () => context
          .coordinator(ledgerCoordinatorProvider)
          .openEntries(categoryId: item.categoryId, month: month.budget.month),
    );
  }

  static String _against(BudgetItem item) {
    if (!item.planned.isPositive) return 'sem previsto';
    final over = item.spent - item.planned;
    final planned = 'previsto ${_brl(item.planned)}';
    return over.isPositive
        ? '$planned · passou ${_brl(over)}'
        : '$planned · ainda cabe ${_brl(item.leftInPlan)}';
  }
}
