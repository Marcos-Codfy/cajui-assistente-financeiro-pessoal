import 'package:domain/src/budget/budget_item.dart';
import 'package:domain/src/budget/budget_plan.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/ledger/category.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O previsto e o gasto de um mês, por categoria (RN-1138).
///
/// Serve para comparar o plano com o que aconteceu. Não diz quanto dinheiro
/// há nem se sobra: isso é do saldo real (`MoneyNow`), que não mistura
/// previsão com fato.
@immutable
final class MonthBudget {
  const new _({
    required this.month,
    required this.cashIncome,
    required this.voucher,
    required this.debtInstallments,
    required this.tithe,
    required this.items,
  });

  /// Monta o mês. [spent] é o gasto por categoria, nas duas moedas;
  /// [cashIncome] é a renda em dinheiro (salários e extras); [voucher] é o
  /// vale do mês; [debtInstallments] são as parcelas que vencem no mês, que
  /// vêm das dívidas e nunca de lançamento digitado.
  factory of({
    required BudgetMonth month,
    required BudgetPlan plan,
    required Map<String, Category> categories,
    required Map<String, Money> spent,
    required Money cashIncome,
    required Money voucher,
    required Money debtInstallments,
  }) {
    return MonthBudget._(
      month: month,
      cashIncome: cashIncome,
      voucher: voucher.orZeroIfNegative,
      debtInstallments: debtInstallments + plan.legacyDebtInstallments,
      tithe: plan.titheOf(cashIncome),
      items: _items(plan, categories, spent),
    );
  }

  static List<BudgetItem> _items(
    BudgetPlan plan,
    Map<String, Category> categories,
    Map<String, Money> spent,
  ) {
    final planned = <String, Money>{};
    final groupOf = <String, Block>{};
    for (final line in plan.lines) {
      planned[line.categoryId] =
          (planned[line.categoryId] ?? Money.zero) + line.amount;
      groupOf.putIfAbsent(line.categoryId, () => line.block);
    }
    return [
      for (final id in {...planned.keys, ...spent.keys})
        BudgetItem(
          categoryId: id,
          block: groupOf[id] ?? categories[id]?.block ?? Block.variable,
          planned: planned[id] ?? Money.zero,
          spent: spent[id] ?? Money.zero,
        ),
    ];
  }

  /// O mês.
  final BudgetMonth month;

  /// A renda do mês em dinheiro: o recebido ou, antes disso, o esperado.
  final Money cashIncome;

  /// O vale do mês. Não é dinheiro: só paga comida (RN-111).
  final Money voucher;

  /// As parcelas de dívida do mês.
  final Money debtInstallments;

  /// O dízimo, um percentual da renda em dinheiro.
  final Money tithe;

  /// Cada categoria, com o previsto e o gasto.
  final List<BudgetItem> items;

  /// As categorias de [block].
  Iterable<BudgetItem> itemsOf(Block block) =>
      items.where((item) => item.block == block);

  /// O previsto de [block]. Nas dívidas, as parcelas que vencem no mês.
  Money plannedOf(Block block) => block == Block.debt
      ? debtInstallments
      : itemsOf(block).fold(Money.zero, (sum, item) => sum + item.planned);

  /// O gasto de verdade em [block], nas duas moedas.
  Money spentOf(Block block) =>
      itemsOf(block).fold(Money.zero, (sum, item) => sum + item.spent);

  /// O gasto do mês em todas as categorias.
  Money get totalSpent =>
      items.fold(Money.zero, (sum, item) => sum + item.spent);
}
