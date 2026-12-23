import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/debts/debt_schedule.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O que já está comprometido num cartão em um mês, antes de qualquer compra
/// nova: as parcelas por vencer e as contas que caem nele todo mês.
@immutable
final class CardCommitment {
  /// Cria o compromisso de [month].
  const new({
    required this.month,
    required this.installments,
    required this.recurring,
  });

  /// O compromisso de [card] em [month].
  factory of(
    CreditCard card, {
    required Finances finances,
    required BudgetMonth month,
  }) {
    final bought = finances.entries
        .where((entry) => entry.installmentPlan?.cardId == card.id)
        .map((entry) => entry.installmentPlan!.installmentDueIn(month))
        .fold(Money.zero, (sum, due) => sum + (due?.amount ?? Money.zero));
    return CardCommitment(
      month: month,
      installments:
          bought +
          DebtSchedule.legacyCardInstallmentsDueIn(
            month,
            cardId: card.id,
            debts: finances.debts,
          ),
      recurring: finances.plannedOnCard(card, month),
    );
  }

  /// Os próximos [count] meses de [card], a partir de [from].
  static List<CardCommitment> ahead(
    CreditCard card, {
    required Finances finances,
    required BudgetMonth from,
    int count = 6,
  }) => [
    for (var i = 0; i < count; i++)
      CardCommitment.of(card, finances: finances, month: from.addMonths(i)),
  ];

  /// O mês em que a fatura vence.
  final BudgetMonth month;

  /// As parcelas que vencem no mês.
  final Money installments;

  /// As contas cadastradas com pagamento neste cartão.
  final Money recurring;

  /// O total comprometido.
  Money get total => installments + recurring;
}
