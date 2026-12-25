import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/day_range.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/coach/month_pace.dart';
import 'package:domain/src/coach/next_step.dart';
import 'package:domain/src/coach/period_report.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O gasto em dinheiro de alguns dias.
typedef WeekSpending = ({DayRange days, Money spent});

/// O relatório de um mês (RN-1205): os números que a tela, o PDF e a Juju
/// mostram. O mês de hoje vai até hoje e se compara com os mesmos dias do mês
/// passado; o mês que já fechou se compara com o anterior inteiro.
@immutable
final class MonthReport {
  const new _({
    required this.month,
    required this.period,
    required this.weeks,
    required this.step,
    required this.pace,
  });

  /// O relatório de [month] em [finances], visto de [today].
  factory of(Finances finances, BudgetMonth month, {required LocalDate today}) {
    final isCurrent = month == today.budgetMonth;
    final range = isCurrent
        ? DayRange.monthToDate(today)
        : DayRange.ofMonth(month);
    return MonthReport._(
      month: month,
      period: PeriodReport.of(finances, range, today: today),
      weeks: [
        for (final days in _weeksOf(range))
          (
            days: days,
            spent: PeriodReport.of(finances, days, today: today).spent.cash,
          ),
      ],
      step: isCurrent ? NextStep.of(finances, today) : null,
      pace: isCurrent ? MonthPace.of(finances, today) : null,
    );
  }

  static const _week = 7;

  /// O mês.
  final BudgetMonth month;

  /// Os totais, as categorias e os lançamentos.
  final PeriodReport period;

  /// O gasto de cada semana: dias 1 a 7, 8 a 14, e assim até o fim.
  final List<WeekSpending> weeks;

  /// A próxima atitude; nula no mês que já fechou.
  final NextStep? step;

  /// O ritmo do mês; nulo no mês que já fechou ou no comecinho dele.
  final MonthPace? pace;

  /// Se o mês ainda está correndo.
  bool get isCurrent => step != null;

  /// O que entrou menos o que saiu da conta.
  Money get result => period.cameIn - period.wentOut;

  /// Se não há nada para contar.
  bool get isEmpty =>
      period.entries.isEmpty && period.cameIn.isZero && period.wentOut.isZero;

  /// A semana em que mais se gastou; nula quando não houve gasto.
  WeekSpending? get heaviestWeek {
    final spent = weeks.where((week) => week.spent.isPositive);
    if (spent.isEmpty) return null;
    return spent.reduce((a, b) => b.spent > a.spent ? b : a);
  }

  static Iterable<DayRange> _weeksOf(DayRange range) sync* {
    var start = range.start;
    while (!start.isAfter(range.end)) {
      final end = start.addDays(_week - 1);
      yield DayRange(start, end.isAfter(range.end) ? range.end : end);
      start = start.addDays(_week);
    }
  }
}
