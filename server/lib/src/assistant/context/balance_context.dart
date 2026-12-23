import 'package:domain/domain.dart';

/// O dinheiro de agora, pronto para citar: o saldo, o que falta pagar e como
/// fica depois. Vai com toda pergunta, para a Juju responder na primeira
/// chamada (RN-1175).
abstract final class BalanceContext {
  /// O saldo de [finances] em [today]. A conta em aberto fica à parte: ela só
  /// sai do saldo quando é paga (RN-1130).
  static Map<String, Object?> of(Finances finances, LocalDate today) {
    final money = finances.moneyOn(today);
    return {
      'dinheiro_agora': {
        'saldo': MoneyFormat.brl(money.balance.amount),
        if (!money.balance.isInformed) 'saldo_parcial': true,
        'falta_pagar': MoneyFormat.brl(money.toPay),
        'saldo_depois_de_pagar_tudo': MoneyFormat.brl(money.afterBills),
      },
    };
  }
}
