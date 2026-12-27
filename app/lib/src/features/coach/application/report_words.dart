import 'dart:math' as math;

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:domain/domain.dart';

/// As frases do relatório de um mês (RN-1205): as mesmas na conversa, na tela
/// e no PDF.
abstract final class ReportWords {
  static String _brl(Money amount) => MoneyFormat.brl(amount);

  /// O nome do relatório.
  static String title(MonthReport report) =>
      'Relatório de ${DateLabels.month(report.month)}';

  /// O resultado do mês em uma frase.
  static String headline(MonthReport report) {
    final result = report.result;
    if (report.isEmpty) return 'Nada registrado neste mês.';
    if (result.isZero) return 'Entrou o mesmo que saiu';
    return result.isNegative
        ? 'Saíram ${_brl(-result)} a mais do que entrou'
        : 'Entraram ${_brl(result)} a mais do que saiu';
  }

  /// O gasto do mês comparado com o anterior.
  static String versus(MonthReport report) {
    final spent = report.period.spent.cash;
    final before = report.period.spentBefore.cash;
    if (report.isCurrent) {
      return CoachWords.versus(spent, before, isMonth: true);
    }
    if (!before.isPositive) return 'Sem gastos no mês anterior para comparar.';
    final gap = spent - before;
    if (gap.isZero) return 'O mesmo que no mês anterior.';
    return gap.isPositive
        ? '${_brl(gap)} a mais que no mês anterior.'
        : '${_brl(-gap)} a menos que no mês anterior.';
  }

  /// Uma categoria comparada com o período anterior.
  static String change(CategoryChange change) {
    if (!change.before.isPositive) return 'Sem gasto no período anterior';
    final gap = change.difference;
    if (gap.isZero) return 'Igual ao período anterior';
    return gap.isPositive
        ? '${_brl(gap)} a mais que antes'
        : '${_brl(-gap)} a menos que antes';
  }

  /// O maior valor entre [changes], de agora ou de antes: o tamanho de todas
  /// as barras sai dele. Nunca zero.
  static int largestOf(Iterable<CategoryChange> changes) => changes.fold(
    1,
    (most, each) =>
        math.max(most, math.max(each.amount.cents, each.before.cents)),
  );

  /// O gasto de cada uma em relação à maior, de 0 a 1.
  static List<double> sharesOf(Iterable<CategoryChange> changes) {
    final most = changes.fold(1, (m, each) => math.max(m, each.amount.cents));
    return [for (final each in changes) each.amount.cents / most];
  }

  /// "Dias 8 a 14".
  static String daysOf(WeekSpending week) {
    final (first, last) = (week.days.start.day, week.days.end.day);
    return first == last ? 'Dia $first' : 'Dias $first a $last';
  }

  /// O que chamou atenção, cada coisa em uma frase.
  static List<String> highlights(MonthReport report) {
    final period = report.period;
    final largest = period.entries.firstOrNull;
    return [
      if (period.biggestRise case final rise?)
        '${rise.name} subiu ${_brl(rise.difference)}.',
      if (period.biggestDrop case final drop?)
        '${drop.name} caiu ${_brl(-drop.difference)}.',
      if (largest != null) _largest(largest),
      if (report.heaviestWeek case final week?) _heaviest(week),
      if (period.silentDays > 0) CoachWords.silent(period.silentDays),
    ];
  }

  static String _largest(Entry entry) =>
      'O maior gasto foi ${entry.description}, ${_brl(entry.amount)}, '
      'em ${DateLabels.long(entry.occurredOn)}.';

  static String _heaviest(WeekSpending week) =>
      'A semana mais cara foi a dos ${daysOf(week).toLowerCase()}: '
      '${_brl(week.spent)}.';

  /// O que fazer agora; nulo quando nada pede atenção ou o mês já fechou.
  static String? advice(MonthReport report) {
    final step = report.step;
    final title = step == null ? null : CoachWords.stepTitle(step);
    if (step == null || title == null) return null;
    return '$title ${CoachWords.stepReason(step)}';
  }
}
