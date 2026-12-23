import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/debts/debt_progress.dart';

/// Em que mês vence a próxima parcela, e o primeiro mês que sai daí (RN-531).
abstract final class NextInstallment {
  /// Se o vencimento no dia [dueDay] ainda não passou em [today].
  static bool isStillDue(int dueDay, LocalDate today) =>
      !today.budgetMonth.dayClamped(dueDay).isBefore(today);

  /// Se a próxima de [progress] é a deste mês. A atrasada conta como deste
  /// mês: é ela que falta pagar.
  static bool isThisMonth(DebtProgress progress, LocalDate today) => !progress
      .debt
      .firstMonth
      .addMonths(progress.paid)
      .isAfter(today.budgetMonth);

  /// O mês da primeira parcela, com [paid] já pagas.
  static BudgetMonth firstMonthOf({
    required int paid,
    required bool nextIsThisMonth,
    required LocalDate today,
  }) => (nextIsThisMonth ? today.budgetMonth : today.budgetMonth.next)
      .addMonths(-paid);
}
