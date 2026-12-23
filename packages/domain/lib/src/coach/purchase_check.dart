import 'package:domain/src/balance/money_now.dart';
import 'package:domain/src/coach/purchase_verdict.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// "Posso comprar?" (RN-1153): o que acontece com o dinheiro se a compra for
/// feita hoje. Nada é lançado.
@immutable
final class PurchaseCheck {
  /// Confere a compra de [price] sobre o dinheiro de hoje [money]. Com
  /// [installments] maior que 1 é no cartão, e o que pesa agora é a parcela.
  const new({required this.money, required this.price, this.installments = 1});

  /// O dinheiro de hoje.
  final MoneyNow money;

  /// O preço inteiro.
  final Money price;

  /// Em quantas vezes.
  final int installments;

  /// Se é parcelada: o saldo de hoje não muda.
  bool get isInstallment => installments > 1;

  /// Quanto pesa em cada mês, arredondado para cima.
  Money get monthly =>
      Money.fromCents((price.cents + installments - 1) ~/ installments);

  /// O saldo logo depois da compra.
  Money get balanceAfter =>
      isInstallment ? money.balance.amount : money.balance.amount - price;

  /// O que fica depois da compra e de todas as contas em aberto.
  Money get afterBills => money.afterBills - monthly;

  /// O mesmo, contando com o salário que ainda deve entrar.
  Money get afterIncome => afterBills + money.expectedIncome;

  /// Quanto faltaria para as contas; zero quando não falta.
  Money get shortfall => (-afterBills).orZeroIfNegative;

  /// A resposta.
  PurchaseVerdict get verdict {
    if (balanceAfter.isNegative) return PurchaseVerdict.notEnough;
    if (!afterBills.isNegative) return PurchaseVerdict.fits;
    return afterIncome.isNegative
        ? PurchaseVerdict.leavesBillsShort
        : PurchaseVerdict.waitsForIncome;
  }
}
