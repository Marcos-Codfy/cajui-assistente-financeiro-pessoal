import 'package:domain/src/balance/money_mood.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/balance/real_balance.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// A foto do dinheiro hoje: quanto tenho, o que falta pagar e quanto fica
/// depois (RN-1136).
///
/// Os três números nunca se misturam. O principal é o saldo real; os outros
/// dois são aviso, e não desconto.
@immutable
final class MoneyNow {
  /// Cria a foto de [today].
  const new({
    required this.today,
    required this.balance,
    required this.obligations,
    required this.expectedIncome,
  });

  /// O dia.
  final LocalDate today;

  /// O dinheiro que há.
  final RealBalance balance;

  /// Os compromissos do mês e os atrasados, pagos e a pagar, por vencimento.
  final List<Obligation> obligations;

  /// O salário do mês que ainda não caiu. Nunca entra no saldo.
  final Money expectedIncome;

  /// O que ainda não foi pago.
  List<Obligation> get open => [
    for (final item in obligations)
      if (item.open.isPositive) item,
  ];

  /// O que já foi pago.
  List<Obligation> get paid => [
    for (final item in obligations)
      if (item.isPaid) item,
  ];

  /// O que passou do vencimento.
  List<Obligation> get late => [
    for (final item in open)
      if (item.isLateOn(today)) item,
  ];

  /// Quanto falta pagar.
  Money get toPay => open.fold(Money.zero, (sum, item) => sum + item.open);

  /// Quanto fica se tudo for pago hoje; negativo quando não dá.
  Money get afterBills => balance.amount - toPay;

  /// Quanto falta para cobrir tudo; zero quando cobre.
  Money get shortfall => (-afterBills).orZeroIfNegative;

  /// A situação em uma palavra.
  MoneyMood get mood {
    if (!afterBills.isNegative) return MoneyMood.calm;
    return (afterBills + expectedIncome).isNegative
        ? MoneyMood.tight
        : MoneyMood.attention;
  }
}
