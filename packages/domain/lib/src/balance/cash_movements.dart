import 'package:domain/src/balance/cash_movement.dart';
import 'package:domain/src/balance/goal_deposit.dart';
import 'package:domain/src/card/settlement.dart';
import 'package:domain/src/income/income_receipt.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/ledger/payment_line.dart';
import 'package:domain/src/ledger/reversal.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender.dart';

/// Tudo o que moveu o dinheiro da casa, a partir dos fatos (RN-1130).
///
/// O vale fica de fora, porque é outra moeda (RN-111). A compra no cartão de
/// crédito também: quem tira o dinheiro da conta é o pagamento da fatura.
abstract final class CashMovements {
  /// Os movimentos dos fatos dados, sem ordem garantida.
  static List<CashMovement> of({
    Iterable<Entry> entries = const [],
    Iterable<Reversal> reversals = const [],
    Iterable<IncomeReceipt> receipts = const [],
    Iterable<Settlement> settlements = const [],
    Iterable<GoalDeposit> deposits = const [],
  }) => [
    ..._entries(entries),
    ..._reversals(reversals),
    ..._receipts(receipts),
    for (final settlement in settlements)
      CashMovement(
        id: 'settlement-${settlement.id}',
        on: settlement.paidOn,
        amount: -settlement.amount,
      ),
    for (final deposit in deposits)
      CashMovement(
        id: 'goal-${deposit.id}',
        on: deposit.on,
        amount: -deposit.amount,
      ),
  ];

  static Iterable<CashMovement> _entries(Iterable<Entry> entries) sync* {
    for (final entry in entries) {
      final amount = paidNow(entry);
      if (!amount.isPositive) continue;
      yield CashMovement(
        id: 'entry-${entry.id}',
        on: entry.occurredOn,
        amount: -amount,
      );
    }
  }

  static Iterable<CashMovement> _reversals(Iterable<Reversal> all) sync* {
    for (final reversal in all) {
      if (!leavesAccount(reversal.line)) continue;
      yield CashMovement(
        id: 'reversal-${reversal.id}',
        on: reversal.occurredOn,
        amount: reversal.line.amount,
      );
    }
  }

  static Iterable<CashMovement> _receipts(Iterable<IncomeReceipt> all) sync* {
    for (final receipt in all) {
      if (receipt.tender != Tender.cash) continue;
      yield CashMovement(
        id: 'income-${receipt.id}',
        on: receipt.receivedOn,
        amount: receipt.amount,
      );
    }
  }

  /// Quanto de [entry] saiu da conta na hora: Pix, débito, boleto e
  /// dinheiro vivo.
  static Money paidNow(Entry entry) => entry.paymentLines
      .where(leavesAccount)
      .fold(Money.zero, (sum, line) => sum + line.amount);

  /// Se [line] tira dinheiro da conta na hora. O vale é outra moeda, e o
  /// crédito só sai quando a fatura é paga.
  static bool leavesAccount(PaymentLine line) =>
      line.tender == Tender.cash && !line.kind.isCreditCard;
}
