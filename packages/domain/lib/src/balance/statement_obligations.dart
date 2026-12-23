import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/card/card_statement.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/debts/debt_schedule.dart';
import 'package:domain/src/money/money.dart';

/// As faturas que vencem num mês (RN-1134).
///
/// A fatura é calculada das compras (RN-330) e segue a regra de qualquer
/// conta: só tira do saldo quando for paga.
abstract final class StatementObligations {
  /// As faturas de [finances] com vencimento em [month] e algum valor.
  static List<Obligation> of(Finances finances, BudgetMonth month) => [
    for (final card in finances.money.cards)
      // A fatura vence no mês em que fecha ou no seguinte (RN-304).
      for (final closing in [month.previous, month])
        if (StatementCycle.closingIn(card, closing) case final cycle
            when cycle.dueMonth == month)
          if (_total(cycle, finances) case final total when total.isPositive)
            _of(card, cycle, total, finances),
  ];

  static Obligation _of(
    CreditCard card,
    StatementCycle cycle,
    Money total,
    Finances finances,
  ) {
    final paid = finances.money.settlements
        .where((s) => s.cardId == card.id && s.dueMonth == cycle.dueMonth)
        .fold(Money.zero, (sum, settlement) => sum + settlement.amount);
    return Obligation(
      kind: ObligationKind.statement,
      id: card.id,
      name: 'Fatura ${card.name}',
      amount: total,
      month: cycle.dueMonth,
      dueOn: cycle.dueOn,
      paidAmount: paid,
      isPaid: paid >= total,
    );
  }

  static Money _total(StatementCycle cycle, Finances finances) =>
      CardStatement.of(
        cycle,
        entries: finances.entries,
        reversals: finances.reversals,
        legacyInstallments: DebtSchedule.legacyCardInstallmentsDueIn(
          cycle.dueMonth,
          cardId: cycle.cardId,
          debts: finances.debts,
        ),
      ).total;
}
