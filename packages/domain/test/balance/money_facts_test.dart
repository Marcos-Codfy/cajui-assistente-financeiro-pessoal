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

  group('RN-350 · apagar e desfazer', () {
    final card = CreditCard.create(
      id: 'c1',
      name: 'Cartão',
      closingDay: 14,
      dueDay: 21,
    ).valueOrNull!;
    Debt debt(String id, {String? cardId}) => Debt.create(
      id: id,
      creditor: id,
      kind: cardId == null ? DebtKind.loan : DebtKind.cardInstallment,
      installmentAmount: const Money.fromCents(1000),
      totalInstallments: 3,
      paidInstallments: 0,
      dueDay: 5,
      firstMonth: _december,
      cardId: cardId,
    ).valueOrNull!;
    ItemRetired retired(
      RetiredKind kind,
      String id,
      int hour, {
      bool back = false,
    }) => ItemRetired(
      kind: kind,
      itemId: id,
      definedAt: _at(hour),
      isRestored: back,
    );
    MoneyFacts read(List<MoneyFact> facts) => MoneyFacts.of(
      facts,
      cards: [card],
      settlements: const [],
      debtPayments: const {},
    );

    test(
      'o cartão apagado sai com as parcelas dele, e a outra dívida fica',
      () {
        final money = read([retired(RetiredKind.card, 'c1', 9)]);

        expect(money.cards, isEmpty);
        expect(
          money.activeDebts([debt('tv', cardId: 'c1'), debt('moto')]).single.id,
          'moto',
        );
      },
    );

    test('vale a última palavra, chegue na ordem que chegar', () {
      final facts = [
        retired(RetiredKind.debt, 'moto', 9),
        retired(RetiredKind.debt, 'moto', 10, back: true),
      ];
      for (final order in [facts, facts.reversed.toList()]) {
        expect(read(order).activeDebts([debt('moto')]), hasLength(1));
      }
    });

    test('apagar uma dívida não apaga o cartão de mesmo identificador', () {
      expect(read([retired(RetiredKind.debt, 'c1', 9)]).cards, hasLength(1));
    });
  });
}
