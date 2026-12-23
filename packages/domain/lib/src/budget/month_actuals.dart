import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/ledger/reversal.dart';
import 'package:domain/src/money/money.dart';

/// O que foi gasto de verdade em cada categoria, num mês, somando as duas
/// moedas.
///
/// Somar dinheiro e vale aqui é só para comparar com o previsto da
/// categoria, que é do mercado inteiro. O saldo nunca usa esta soma: ele
/// conta só o dinheiro (RN-111, RN-1130).
///
/// A compra parcelada no cartão entra só pela parte à vista: as parcelas
/// vêm da dívida (RN-312). O estorno abate a categoria do lançamento, no mês
/// em que aconteceu.
abstract final class MonthActuals {
  /// O gasto por categoria em [month].
  static Map<String, Money> byCategory(
    BudgetMonth month, {
    required Iterable<Entry> entries,
    Iterable<Reversal> reversals = const [],
  }) {
    final spent = <String, Money>{};
    final categoryOf = <String, String>{};
    for (final entry in entries) {
      categoryOf[entry.id] = entry.categoryId;
      final amounts = entry.spentIn(month);
      _add(spent, entry.categoryId, amounts.cash + amounts.mealVoucher);
    }
    for (final reversal in reversals) {
      final category = categoryOf[reversal.entryId];
      if (category == null) continue;
      if (reversal.occurredOn.budgetMonth != month) continue;
      _add(spent, category, -reversal.line.amount);
    }
    return spent;
  }

  static void _add(Map<String, Money> spent, String category, Money amount) {
    if (amount.isZero) return;
    spent[category] = (spent[category] ?? Money.zero) + amount;
  }
}
