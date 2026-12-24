import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _month = BudgetMonth(2026, 12);

IncomeSource _salary(String id, int day, {BudgetMonth? until}) => IncomeSource(
  id: id,
  name: id,
  tender: Tender.cash,
  expectedAmount: const Money.fromCents(300000),
  expectedDay: day,
  inactiveFrom: until,
);

IncomeReceipt _receipt(int cents, int day, {String? from}) => IncomeReceipt(
  id: 'r$day',
  tender: Tender.cash,
  amount: Money.fromCents(cents),
  receivedOn: LocalDate(2026, 12, day),
  sourceId: from,
);

void main() {
  test('RN-1138 · o salário só aparece como recebido quando há entrada', () {
    final salaries = SalaryOfMonth.all(
      _month,
      sources: [_salary('beto', 20), _salary('ana', 5)],
      receipts: [_receipt(290000, 6, from: 'ana')],
    );

    expect([for (final s in salaries) s.source.id], ['ana', 'beto']);
    expect(salaries.first.hasArrived, isTrue);
    expect(salaries.first.amount, const Money.fromCents(290000));
    expect(salaries.last.hasArrived, isFalse);
    expect(salaries.last.amount, const Money.fromCents(300000));
  });

  test('a entrada avulsa parecida conta como o salário; a pequena, não', () {
    SalaryOfMonth only(IncomeReceipt receipt) => SalaryOfMonth.all(
      _month,
      sources: [_salary('ana', 5)],
      receipts: [receipt],
    ).single;

    expect(only(_receipt(299000, 6)).hasArrived, isTrue);
    expect(only(_receipt(5000, 6)).hasArrived, isFalse);
  });

  test('salário encerrado não é esperado', () {
    expect(
      SalaryOfMonth.all(
        _month,
        sources: [_salary('ana', 5, until: _month)],
        receipts: const [],
      ),
      isEmpty,
    );
  });
}
