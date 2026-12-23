import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:meta/meta.dart';

/// Os dias de [start] a [end], os dois inclusive.
@immutable
final class DayRange {
  /// Cria o intervalo.
  const new(this.start, this.end) : _byMonth = false;

  const new _month(this.start, this.end) : _byMonth = true;

  /// O mês [month] inteiro.
  new ofMonth(BudgetMonth month) : this._month(month.firstDay, month.lastDay);

  /// Os sete dias que terminam em [day].
  new weekEnding(LocalDate day) : this(day.addDays(-6), day);

  /// O mês de [today] até hoje.
  new monthToDate(LocalDate today)
    : this._month(today.budgetMonth.firstDay, today);

  /// O primeiro dia.
  final LocalDate start;

  /// O último dia.
  final LocalDate end;

  /// Se é um mês, inteiro ou até um dia. A semana de 1 a 7 tem os mesmos
  /// dias do mês até o dia 7, e se compara com outra coisa.
  final bool _byMonth;

  /// Quantos dias há.
  int get length => start.daysUntil(end) + 1;

  /// Se [day] está dentro.
  bool contains(LocalDate day) => !day.isBefore(start) && !day.isAfter(end);

  /// O intervalo anterior que dá para comparar com este.
  ///
  /// O mês até o dia 10 se compara com os dez primeiros dias do mês
  /// passado, e não com o mês passado inteiro: senão todo começo de mês
  /// pareceria uma economia enorme. O resto se compara com os mesmos tantos
  /// dias logo antes.
  DayRange get before {
    if (_byMonth) {
      final month = start.budgetMonth;
      final last = month.previous;
      final isWhole = end == month.lastDay;
      return DayRange(
        last.firstDay,
        isWhole ? last.lastDay : last.dayClamped(end.day),
      );
    }
    return DayRange(start.addDays(-length), start.addDays(-1));
  }

  @override
  bool operator ==(Object other) =>
      other is DayRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start..$end';
}
