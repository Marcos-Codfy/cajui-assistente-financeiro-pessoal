import 'package:domain/src/card/card_statement_line.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/debts/debt_kind.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/money/money.dart';

/// O que há dentro de uma fatura, item por item (RN-331).
///
/// Segue as mesmas regras de `CardStatement`: a soma das linhas é o total da
/// fatura antes dos estornos.
abstract final class CardStatementLines {
  /// As linhas da fatura do ciclo [cycle], das maiores para as menores.
  static List<CardStatementLine> of(
    StatementCycle cycle, {
    required Iterable<Entry> entries,
    Iterable<Debt> debts = const [],
  }) => [
    for (final entry in entries) ?_fromEntry(cycle, entry),
    for (final debt in debts) ?_fromDebt(cycle, debt),
  ]..sort((a, b) => b.amount.compareTo(a.amount));

  static CardStatementLine? _fromEntry(StatementCycle cycle, Entry entry) {
    final plan = entry.installmentPlan;
    if (plan != null && plan.cardId == cycle.cardId) {
      final due = plan.installmentDueIn(cycle.dueMonth);
      if (due == null) return null;
      return CardStatementLine.installment(
        name: entry.description,
        amount: due.amount,
        number: due.number,
        total: plan.count,
        entryId: entry.id,
      );
    }
    if (!cycle.contains(entry.occurredOn)) return null;
    final amount = entry.paymentLines
        .where(
          (line) =>
              line.kind.isCreditCard && line.paymentMethodId == cycle.cardId,
        )
        .fold(Money.zero, (sum, line) => sum + line.amount);
    if (!amount.isPositive) return null;
    return CardStatementLine.purchase(
      name: entry.description,
      amount: amount,
      on: entry.occurredOn,
      categoryId: entry.categoryId,
      entryId: entry.id,
    );
  }

  static CardStatementLine? _fromDebt(StatementCycle cycle, Debt debt) {
    final isHere =
        debt.kind == DebtKind.cardInstallment && debt.cardId == cycle.cardId;
    if (!isHere) return null;
    final amount = debt.installmentDueIn(cycle.dueMonth);
    if (!amount.isPositive) return null;
    return CardStatementLine.installment(
      name: debt.creditor,
      amount: amount,
      number: debt.firstMonth.monthsUntil(cycle.dueMonth) + 1,
      total: debt.totalInstallments,
      debtId: debt.id,
    );
  }
}
