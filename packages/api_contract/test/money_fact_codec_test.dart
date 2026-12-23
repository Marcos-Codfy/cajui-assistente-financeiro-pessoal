import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _at = DateTime.utc(2026, 12, 10, 15, 30);

final List<MoneyFact> _facts = [
  BalanceInformed(
    BalanceAnchor(
      amount: const Money.fromCents(-1250),
      on: LocalDate(2026, 12, 10),
      covered: const {'entry-e1', 'income-r1'},
      definedAt: _at,
    ),
  ),
  BillLinked(
    const BillPayment(
      billId: 'luz',
      month: BudgetMonth(2026, 9),
      entryId: 'e1',
    ),
    definedAt: _at,
    isUndone: true,
  ),
  const SettlementUndone('s1'),
  ItemRetired(
    kind: RetiredKind.debt,
    itemId: 'd1',
    definedAt: _at,
    isRestored: true,
  ),
  GoalDefined(
    SavingsGoal(
      id: 'g1',
      name: 'Reserva',
      target: const Money.fromCents(100000),
      byMonth: const BudgetMonth(2027, 6),
      definedAt: _at,
    ),
  ),
  GoalMoved(
    GoalDeposit(
      id: 'd1',
      goalId: 'g1',
      amount: const Money.fromCents(-5000),
      on: LocalDate(2026, 12, 10),
    ),
  ),
  CoachNoted(
    CoachNote(
      id: 'n1',
      kind: CoachNoteKind.agreement,
      text: 'No máximo dois deliverys',
      reviewOn: LocalDate(2026, 12, 13),
      isClosed: true,
      wasKept: false,
      definedAt: _at,
    ),
  ),
];

/// O fato [fact] depois de passar pelo servidor.
MoneyFact _travel(MoneyFact fact) {
  final type = MoneyFactCodec.typeOf(fact);
  final read = DeviceFact.read({
    'id': fact.id,
    'type': type,
    'payload': MoneyFactCodec.encode(fact),
  });
  return MoneyFactCodec.decode(type, read.payload);
}

Matcher get _refused => throwsFormatException;

void main() {
  test('cada fato do dinheiro volta do servidor igual, com o mesmo '
      'identificador', () {
    expect(
      {for (final f in _facts) MoneyFactCodec.typeOf(f)},
      {...MoneyFactCodec.types},
    );
    for (final fact in _facts) {
      final back = _travel(fact);

      expect(back.id, fact.id);
      expect(MoneyFactCodec.encode(back), MoneyFactCodec.encode(fact));
    }
  });

  group('T-05 · o servidor recusa o que não fecha', () {
    void refuses(String name, String type, Map<String, Object?> change) {
      test(name, () {
        final fact = _facts.firstWhere((f) => MoneyFactCodec.typeOf(f) == type);

        expect(
          () => DeviceFact.read({
            'id': 'x',
            'type': type,
            'payload': {...MoneyFactCodec.encode(fact), ...change},
          }),
          _refused,
        );
      });
    }

    refuses('saldo com centavos quebrados', MoneyFactCodec.balanceInformed, {
      'amountCents': 12.5,
    });
    refuses('dia impossível', MoneyFactCodec.balanceInformed, {
      'on': '2026-02-31',
    });
    refuses('sem carimbo com fuso', MoneyFactCodec.billLinked, {
      'definedAt': '2026-12-10T15:30:00',
    });
    refuses('mês impossível', MoneyFactCodec.billLinked, {'month': '2026-13'});
    refuses('meta de valor zero', MoneyFactCodec.goalDefined, {
      'targetCents': 0,
    });
    refuses('guardar zero', MoneyFactCodec.goalMoved, {'amountCents': 0});
    refuses('anotação longa demais', MoneyFactCodec.coachNoted, {
      'text': 'x' * (CoachNote.maxText + 1),
    });
    refuses('campo que ninguém conhece', MoneyFactCodec.coachNoted, {
      'dono': 'alguém',
    });
  });
}
