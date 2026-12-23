import 'package:domain/src/balance/cash_movements.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/day_range.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O ritmo do mês (RN-1154): se o dia a dia continuar como está, com quanto
/// o mês termina. É estimativa, e quem mostra diz que é.
@immutable
final class MonthPace {
  const new _({
    required this.spent,
    required this.perDay,
    required this.daysLeft,
    required this.endsWith,
  });

  /// O ritmo de [finances] em [today]; nulo antes do dia [minDays], quando
  /// uma compra só já entortaria a média.
  ///
  /// Conta só o dia a dia pago na hora: conta fixa já está em "falta
  /// pagar", o cartão sai na fatura, e o gasto marcado como fora do padrão
  /// não se repete (RN-648).
  static MonthPace? of(Finances finances, LocalDate today) {
    if (today.day < minDays) return null;
    final range = DayRange.monthToDate(today);
    var spent = Money.zero;
    for (final entry in finances.entries) {
      final block = finances.categories[entry.categoryId]?.block;
      if (block != Block.variable || entry.isExceptional) continue;
      if (!range.contains(entry.occurredOn)) continue;
      spent += CashMovements.paidNow(entry);
    }
    final money = finances.moneyOn(today);
    final perDay = Money.fromCents(spent.cents ~/ range.length);
    final daysLeft = today.daysUntil(today.budgetMonth.lastDay);
    return MonthPace._(
      spent: spent,
      perDay: perDay,
      daysLeft: daysLeft,
      endsWith: money.afterBills + money.expectedIncome - perDay * daysLeft,
    );
  }

  /// A partir de que dia a média quer dizer alguma coisa.
  static const minDays = 5;

  /// O dia a dia pago até hoje.
  final Money spent;

  /// A média por dia.
  final Money perDay;

  /// Quantos dias faltam, sem contar hoje.
  final int daysLeft;

  /// Com quanto o mês termina nesse ritmo, depois das contas e do salário
  /// esperado.
  final Money endsWith;
}
