import 'package:domain/src/balance/flow_group.dart';
import 'package:domain/src/balance/month_flow.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/budget/month_record.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Quanto um grupo mudou de um mês para o outro. Positivo é gasto maior.
typedef GroupChange = ({FlowGroup group, Money difference});

/// O que dizer de um mês ao lado do anterior (RN-1162).
@immutable
final class MonthFeedback {
  const new _({
    required this.record,
    required this.balanceChange,
    required this.biggestRise,
    required this.biggestFall,
  });

  /// A comparação de [month] com o mês de antes. Sem mês anterior no
  /// [history], não há com o que comparar, e as mudanças ficam nulas.
  factory of(
    Finances finances,
    BudgetMonth month, {
    required List<MonthRecord> history,
  }) {
    MonthRecord? find(BudgetMonth wanted) =>
        history.where((record) => record.month == wanted).firstOrNull;
    final record = find(month) ?? finances.recordOf(month);
    final before = find(month.previous);
    final changes = before == null
        ? const <GroupChange>[]
        : _changes(finances, month);
    return MonthFeedback._(
      record: record,
      balanceChange: before == null ? null : record.leftOver - before.leftOver,
      biggestRise: changes
          .where((change) => change.difference.isPositive)
          .firstOrNull,
      biggestFall: changes.reversed
          .where((change) => change.difference.isNegative)
          .firstOrNull,
    );
  }

  /// Quantos meses seguidos, a partir do mais novo, fecharam no positivo. O
  /// mês de [today] não conta: ele ainda está correndo.
  static int streakOf(List<MonthRecord> history, BudgetMonth today) => history
      .where((record) => record.month.isBefore(today))
      .takeWhile((record) => record.leftOver.isPositive)
      .length;

  /// Do que mais subiu ao que mais caiu.
  static List<GroupChange> _changes(Finances finances, BudgetMonth month) {
    final now = MonthFlow.of(finances, month);
    final then = MonthFlow.of(finances, month.previous);
    return [
      for (final group in FlowGroup.values)
        (group: group, difference: now.spentOn(group) - then.spentOn(group)),
    ]..sort((a, b) => b.difference.compareTo(a.difference));
  }

  /// Os números do mês.
  final MonthRecord record;

  /// Quanto o saldo do mês mudou; nulo no primeiro mês.
  final Money? balanceChange;

  /// O grupo que mais cresceu.
  final GroupChange? biggestRise;

  /// O grupo que mais diminuiu.
  final GroupChange? biggestFall;
}
