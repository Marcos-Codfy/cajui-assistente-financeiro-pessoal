import 'package:domain/src/balance/money_now.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/day_range.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/coach/next_step_kind.dart';
import 'package:domain/src/coach/period_report.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// A próxima atitude (RN-1151): uma só, a que mais importa hoje.
///
/// Uma lista de conselhos não vira ação; uma frase com nome e valor vira. A
/// escolha é do domínio, para a tela e a Juju dizerem a mesma coisa.
@immutable
final class NextStep {
  /// Cria o passo.
  const new(this.kind, {this.name, this.amount, this.on});

  /// O passo de [finances] em [today].
  factory of(Finances finances, LocalDate today) {
    final money = finances.moneyOn(today);
    return _bill(money) ??
        _balance(money) ??
        _agreement(finances, today) ??
        _upcoming(money) ??
        _category(finances, today) ??
        _goal(finances, money, today) ??
        const NextStep(NextStepKind.carryOn);
  }

  /// Quantos dias antes do vencimento a conta vira o próximo passo.
  static const _soon = 3;

  /// O que fazer.
  final NextStepKind kind;

  /// De quê: a conta, a categoria, a meta ou o combinado.
  final String? name;

  /// Quanto.
  final Money? amount;

  /// Até quando.
  final LocalDate? on;

  /// Com um lançamento parecido, mandar pagar faria a pessoa pagar duas
  /// vezes: primeiro se pergunta.
  static NextStepKind _payOrConfirm(Obligation item, NextStepKind kind) =>
      item.likelyEntryId == null ? kind : NextStepKind.confirmPayment;

  static NextStep? _bill(MoneyNow money) {
    final late = money.late.firstOrNull;
    if (late != null) {
      return NextStep(
        _payOrConfirm(late, NextStepKind.payLate),
        name: late.name,
        amount: late.open,
        on: late.dueOn,
      );
    }
    // Sem o saldo do banco, "falta dinheiro" seria um palpite.
    final missing = money.afterBills + money.expectedIncome;
    if (!money.balance.isInformed || !missing.isNegative) return null;
    return NextStep(NextStepKind.coverShortfall, amount: -missing);
  }

  static NextStep? _balance(MoneyNow money) => money.balance.isInformed
      ? null
      : const NextStep(NextStepKind.informBalance);

  static NextStep? _agreement(Finances finances, LocalDate today) {
    final due = finances.money.openNotes
        .where((note) => note.isDueOn(today))
        .firstOrNull;
    return due == null
        ? null
        : NextStep(
            NextStepKind.reviewAgreement,
            name: due.text,
            on: due.reviewOn,
          );
  }

  static NextStep? _upcoming(MoneyNow money) {
    for (final item in money.open) {
      final due = item.dueOn;
      if (due == null || money.today.daysUntil(due) > _soon) continue;
      return NextStep(
        _payOrConfirm(item, NextStepKind.payNext),
        name: item.name,
        amount: item.open,
        on: due,
      );
    }
    return null;
  }

  static NextStep? _category(Finances finances, LocalDate today) {
    final rise = PeriodReport.of(
      finances,
      DayRange.monthToDate(today),
      today: today,
    ).biggestRise;
    return rise == null
        ? null
        : NextStep(
            NextStepKind.watchCategory,
            name: rise.name,
            amount: rise.difference,
          );
  }

  /// A meta com prazo em que ainda não se guardou nada neste mês, e só se o
  /// dinheiro dá.
  static NextStep? _goal(Finances finances, MoneyNow money, LocalDate today) {
    final month = today.budgetMonth;
    final savedNow = {
      for (final deposit in finances.money.deposits)
        if (month.contains(deposit.on)) deposit.goalId,
    };
    for (final progress in finances.money.openGoals) {
      final amount = progress.perMonth(month);
      if (amount == null || savedNow.contains(progress.goal.id)) continue;
      if (amount > money.afterBills) continue;
      return NextStep(
        NextStepKind.saveForGoal,
        name: progress.goal.name,
        amount: amount,
      );
    }
    return null;
  }
}
