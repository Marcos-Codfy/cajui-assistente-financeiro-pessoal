import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _today = BudgetMonth(2026, 12);

MonthRecord _record(int month, int left) => MonthRecord(
  month: BudgetMonth(2026, month),
  cameIn: Money.fromCents(left > 0 ? left : 0),
  wentOut: Money.fromCents(left < 0 ? -left : 0),
  stillOwed: Money.zero,
);

void main() {
  test('RN-1162 · o mês corrente não conta na sequência, e um mês no '
      'vermelho a encerra', () {
    expect(
      MonthFeedback.streakOf([
        _record(12, -100),
        _record(11, 500),
        _record(10, 300),
        _record(9, -10),
        _record(8, 900),
      ], _today),
      2,
    );
    expect(MonthFeedback.streakOf([_record(12, 900)], _today), 0);
  });

  test('RN-1162 · mês que fecha no zero não é positivo', () {
    expect(MonthFeedback.streakOf([_record(11, 0)], _today), 0);
  });

  test('RN-1162 · sem mês anterior não há comparação', () {
    const finances = Finances(categories: {}, plans: []);
    final first = MonthFeedback.of(
      finances,
      const BudgetMonth(2026, 11),
      history: [_record(11, 500)],
    );

    expect(first.balanceChange, isNull);
    expect(first.biggestRise, isNull);
  });

  test('RN-1162 · diz quanto o saldo mudou e o grupo que mais subiu', () {
    GoalDeposit saved(int month, int cents) => GoalDeposit(
      id: 'd$month',
      goalId: 'g',
      amount: Money.fromCents(cents),
      on: LocalDate(2026, month, 5),
    );
    final finances = Finances(
      categories: const {},
      plans: const [],
      money: MoneyFacts(deposits: [saved(10, 100), saved(11, 400)]),
    );
    final feedback = MonthFeedback.of(
      finances,
      const BudgetMonth(2026, 11),
      history: [_record(11, 200), _record(10, 500)],
    );

    expect(feedback.balanceChange, const Money.fromCents(-300));
    expect(feedback.biggestRise!.group, FlowGroup.savings);
    expect(feedback.biggestRise!.difference, const Money.fromCents(300));
    expect(feedback.biggestFall, isNull);
  });
}
