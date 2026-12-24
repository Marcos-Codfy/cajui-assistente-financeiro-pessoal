import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/debts/debt_kind.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/shared/result.dart';

/// A compra parcelada que começou antes do app (RN-351).
///
/// A pessoa só sabe dizer "estou na 4 de 10". O mês em que tudo começou e o
/// mês em que acaba saem da fatura que está aberta hoje.
abstract final class CardInstallmentInProgress {
  /// Cadastra a parcela [nextNumber] de [total], que será cobrada na fatura
  /// aberta de [card] em [today].
  static Result<Debt> create({
    required String id,
    required CreditCard card,
    required String description,
    required Money amount,
    required int total,
    required int nextNumber,
    required LocalDate today,
    DateTime? definedAt,
  }) => Debt.create(
    id: id,
    creditor: description,
    kind: DebtKind.cardInstallment,
    installmentAmount: amount,
    totalInstallments: total,
    paidInstallments: nextNumber - 1,
    dueDay: card.dueDay,
    firstMonth: StatementCycle.containing(
      card,
      today,
    ).dueMonth.addMonths(1 - nextNumber),
    cardId: card.id,
    definedAt: definedAt,
  );

  /// Qual parcela de [debt] entra na fatura aberta de [card] em [today].
  /// Passa do total quando a compra já acabou.
  static int nextNumberOf(
    Debt debt, {
    required CreditCard card,
    required LocalDate today,
  }) =>
      debt.firstMonth.monthsUntil(
        StatementCycle.containing(card, today).dueMonth,
      ) +
      1;
}
