import 'package:domain/domain.dart';
import 'package:test/test.dart';

Money _brl(num reais) => Money.fromCents((reais * 100).round());

const _december = BudgetMonth(2026, 12);

SavingsGoal _goal({BudgetMonth? by}) => SavingsGoal(
  id: 'reserva',
  name: 'Reserva',
  target: _brl(1000),
  byMonth: by,
  definedAt: DateTime.utc(2026, 12),
);

GoalDeposit _deposit(String id, num reais, {String goal = 'reserva'}) =>
    GoalDeposit(
      id: id,
      goalId: goal,
      amount: _brl(reais),
      on: LocalDate(2026, 12, 5),
    );

void main() {
  group('RN-1142 · o andamento da meta', () {
    test('soma o guardado, desconta o que voltou e ignora outra meta', () {
      final progress = GoalProgress.of(_goal(), [
        _deposit('d1', 300),
        _deposit('d2', -50),
        _deposit('d3', 900, goal: 'viagem'),
      ]);

      expect(progress.saved, _brl(250));
      expect(progress.missing, _brl(750));
      expect(progress.percent, 25);
    });

    test('por mês, arredonda para cima: 1.000 em 3 meses são 333,34', () {
      final progress = GoalProgress.of(
        _goal(by: const BudgetMonth(2027, 2)),
        const [],
      );

      expect(progress.perMonth(_december), _brl(333.34));
    });

    test('prazo vencido pede tudo o que falta; sem prazo, não pede nada', () {
      expect(
        GoalProgress.of(_goal(by: const BudgetMonth(2026, 10)), [
          _deposit('d1', 400),
        ]).perMonth(_december),
        _brl(600),
      );
      expect(GoalProgress.of(_goal(), const []).perMonth(_december), isNull);
    });

    test('passar do valor para em 100% e não deixa falta negativa', () {
      final progress = GoalProgress.of(_goal(by: _december), [
        _deposit('d1', 1200),
      ]);

      expect(progress.isReached, isTrue);
      expect((progress.missing, progress.percent), (Money.zero, 100));
      expect(progress.perMonth(_december), isNull);
    });
  });
}
