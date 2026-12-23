import 'package:domain/src/balance/balance_anchor.dart';
import 'package:domain/src/balance/cash_movement.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/day_range.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O dinheiro que a pessoa tem de verdade (RN-1130).
///
/// Só muda com o que aconteceu: entrou, saiu, pagou. Uma conta cadastrada
/// não mexe nele até a pessoa dizer que pagou.
@immutable
final class RealBalance {
  const new _({
    required this.amount,
    required this.cameIn,
    required this.wentOut,
    required this.since,
    required this.isInformed,
  });

  /// O saldo ao fim de [today]. Com [anchor], parte do saldo informado; sem
  /// ele, é só o que entrou menos o que saiu no mês, e [isInformed] diz que
  /// falta contar quanto havia na conta (RN-1132).
  factory of(
    Iterable<CashMovement> movements, {
    required LocalDate today,
    BalanceAnchor? anchor,
  }) {
    final since = anchor?.on ?? today.budgetMonth.firstDay;
    final counted = movements.where(
      (move) =>
          !move.on.isAfter(today) &&
          !move.on.isBefore(since) &&
          !_isCovered(move, anchor),
    );
    final (cameIn, wentOut) = _flow(counted);
    return RealBalance._(
      amount: (anchor?.amount ?? Money.zero) + cameIn - wentOut,
      cameIn: cameIn,
      wentOut: wentOut,
      since: since,
      isInformed: anchor != null,
    );
  }

  /// Quanto entrou e quanto saiu de verdade em [month].
  static (Money, Money) flowIn(
    BudgetMonth month,
    Iterable<CashMovement> movements,
  ) => flowOver(DayRange.ofMonth(month), movements);

  /// Quanto entrou e quanto saiu de verdade nos dias de [range].
  static (Money, Money) flowOver(
    DayRange range,
    Iterable<CashMovement> movements,
  ) => _flow(movements.where((move) => range.contains(move.on)));

  /// O dinheiro na conta.
  final Money amount;

  /// O que entrou desde [since].
  final Money cameIn;

  /// O que saiu desde [since], sem sinal.
  final Money wentOut;

  /// O dia de onde a conta parte.
  final LocalDate since;

  /// Se a pessoa já informou o saldo do banco alguma vez.
  final bool isInformed;

  static bool _isCovered(CashMovement move, BalanceAnchor? anchor) =>
      anchor != null &&
      move.on == anchor.on &&
      anchor.covered.contains(move.id);

  static (Money, Money) _flow(Iterable<CashMovement> movements) {
    var (cameIn, wentOut) = (Money.zero, Money.zero);
    for (final move in movements) {
      if (move.amount.isNegative) {
        wentOut -= move.amount;
      } else {
        cameIn += move.amount;
      }
    }
    return (cameIn, wentOut);
  }
}
