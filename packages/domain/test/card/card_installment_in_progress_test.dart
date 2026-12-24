import 'package:domain/domain.dart';
import 'package:test/test.dart';

CreditCard _card({int closing = 14, int due = 21}) => CreditCard.create(
  id: 'c1',
  name: 'Cartão',
  closingDay: closing,
  dueDay: due,
).valueOrNull!;

Result<Debt> _create({
  required int next,
  CreditCard? card,
  int total = 10,
  LocalDate? today,
}) => CardInstallmentInProgress.create(
  id: 'd1',
  card: card ?? _card(),
  description: 'TV',
  amount: const Money.fromCents(12000),
  total: total,
  nextNumber: next,
  today: today ?? LocalDate(2026, 12, 23),
);

Money _legacy(Debt debt, BudgetMonth month) =>
    DebtSchedule.legacyCardInstallmentsDueIn(
      month,
      cardId: 'c1',
      debts: [debt],
    );

void main() {
  test('RN-351 · "4 de 10" na fatura de janeiro começou em outubro e termina '
      'em julho', () {
    final debt = _create(next: 4).valueOrNull!;

    expect(debt.firstMonth, const BudgetMonth(2026, 10));
    expect(debt.payoffForecast, const BudgetMonth(2027, 7));
    expect(debt.outstandingBalance, const Money.fromCents(84000));
    expect(
      _legacy(debt, const BudgetMonth(2027, 1)),
      const Money.fromCents(12000),
    );
    expect(_legacy(debt, const BudgetMonth(2027, 8)), Money.zero);
  });

  test('RN-351 · cartão que vence no mês seguinte ao fechamento', () {
    final debt = _create(
      next: 1,
      card: _card(closing: 25, due: 5),
    ).valueOrNull!;

    expect(debt.firstMonth, const BudgetMonth(2027, 1));
  });

  test('RN-351 · reabrir o cadastro no mês seguinte mostra a parcela '
      'seguinte', () {
    final debt = _create(next: 4).valueOrNull!;

    expect(
      CardInstallmentInProgress.nextNumberOf(
        debt,
        card: _card(),
        today: LocalDate(2027, 1, 23),
      ),
      5,
    );
  });

  test('parcela que passa do total é recusada', () {
    expect(_create(next: 12).failureOrNull, isNotNull);
    expect(_create(next: 0).failureOrNull, isNotNull);
  });
}
