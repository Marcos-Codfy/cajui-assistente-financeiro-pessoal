import 'package:domain/src/balance/goal_deposit.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/goals/savings_goal.dart';
import 'package:domain/src/indicators/percent.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Como anda uma meta: quanto há, quanto falta e quanto guardar por mês
/// para chegar no prazo (RN-1142).
@immutable
final class GoalProgress {
  /// Cria o andamento de [goal], com [saved] guardado.
  const new({required this.goal, required this.saved});

  /// O andamento de [goal] a partir de todos os [deposits].
  factory of(SavingsGoal goal, Iterable<GoalDeposit> deposits) => GoalProgress(
    goal: goal,
    saved: deposits
        .where((deposit) => deposit.goalId == goal.id)
        .fold(Money.zero, (sum, deposit) => sum + deposit.amount),
  );

  /// A meta.
  final SavingsGoal goal;

  /// Quanto já foi guardado.
  final Money saved;

  /// Quanto falta; zero quando chegou.
  Money get missing => (goal.target - saved).orZeroIfNegative;

  /// Se já chegou no valor.
  bool get isReached => !missing.isPositive;

  /// O quanto já foi, de 0 a 100.
  int get percent =>
      (Percent.of(saved.orZeroIfNegative, goal.target) ?? 0).clamp(0, 100);

  /// Quanto guardar por mês, contando [current], para chegar no prazo.
  /// Arredonda para cima, senão o último mês ficaria devendo centavos. Nulo
  /// sem prazo; com o prazo vencido, é tudo o que falta.
  Money? perMonth(BudgetMonth current) {
    final by = goal.byMonth;
    if (by == null || isReached) return null;
    final months = current.monthsUntil(by) + 1;
    if (months <= 1) return missing;
    return Money.fromCents((missing.cents + months - 1) ~/ months);
  }
}
