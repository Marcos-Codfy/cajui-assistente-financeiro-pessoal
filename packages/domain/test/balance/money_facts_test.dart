import 'package:domain/domain.dart';
import 'package:test/test.dart';

DateTime _at(int hour) => DateTime.utc(2026, 12, 10, hour);

const _december = BudgetMonth(2026, 12);

BillLinked _link(String bill, int hour, {bool undone = false}) => BillLinked(
  BillPayment(billId: bill, month: _december, entryId: 'e1'),
  definedAt: _at(hour),
  isUndone: undone,
);

SavingsGoal _goal(String name, int hour, {bool closed = false}) => SavingsGoal(
  id: 'g1',
  name: name,
  target: const Money.fromCents(100000),
  definedAt: _at(hour),
  isClosed: closed,
);

CoachNote _note({required int hour, LocalDate? reviewOn}) => CoachNote(
  id: 'n1',
  kind: CoachNoteKind.agreement,
  text: 'No máximo dois deliverys',
  definedAt: _at(hour),
  reviewOn: reviewOn,
);

MoneyFacts _read(List<MoneyFact> facts, {List<Settlement> paid = const []}) =>
    MoneyFacts.of(
      facts,
      cards: const [],
      settlements: paid,
      debtPayments: const {},
    );

void main() {
  group('dois celulares com os mesmos fatos chegam ao mesmo lugar', () {
    test('RN-1133 · o lançamento religado a outra conta paga só a última, em '
        'qualquer ordem', () {
      final facts = [_link('luz', 9), _link('agua', 10)];

      for (final order in [facts, facts.reversed.toList()]) {
        expect(_read(order).billPayments.single.billId, 'agua');
      }
    });

    test('RN-1133 · desfazer a ligação devolve a conta para "falta pagar"', () {
      expect(
        _read([_link('luz', 11, undone: true), _link('luz', 9)]).billPayments,
        isEmpty,
      );
    });

    test('RN-1140 · a meta é a versão mais nova, e a encerrada sai da lista '
        'aberta', () {
      final renamed = _read([
        GoalDefined(_goal('Viagem', 10)),
        GoalDefined(_goal('Reserva', 9)),
      ]);
      final closed = _read([
        GoalDefined(_goal('Viagem', 10, closed: true)),
        GoalDefined(_goal('Reserva', 9)),
      ]);

      expect(renamed.openGoals.single.goal.name, 'Viagem');
      expect(closed.openGoals, isEmpty);
    });

    test('RN-1141 · o mesmo depósito duas vezes guarda uma', () {
      final deposit = GoalMoved(
        GoalDeposit(
          id: 'd1',
          goalId: 'g1',
          amount: const Money.fromCents(5000),
          on: LocalDate(2026, 12, 9),
        ),
      );

      expect(_read([deposit, deposit]).deposits, hasLength(1));
    });

    test('a fatura desfeita sai dos pagamentos', () {
      final settlement = Settlement(
        id: 's1',
        cardId: 'c1',
        dueMonth: _december,
        amount: const Money.fromCents(5000),
        paidOn: LocalDate(2026, 12, 9),
      );

      expect(
        _read(const [SettlementUndone('s1')], paid: [settlement]).settlements,
        isEmpty,
      );
    });
  });

  test('RN-1150 · o combinado chega ao dia de conferir, e encerrado não cobra '
      'mais', () {
    final note = _note(hour: 9, reviewOn: LocalDate(2026, 12, 13));

    expect(note.isDueOn(LocalDate(2026, 12, 12)), isFalse);
    expect(note.isDueOn(LocalDate(2026, 12, 13)), isTrue);
    final closed = note.closed(_at(20), kept: true);
    expect(closed.isDueOn(LocalDate(2026, 12, 14)), isFalse);
    expect(
      _read([CoachNoted(closed), CoachNoted(note)]).notes.single.wasKept,
      isTrue,
    );
  });
}
