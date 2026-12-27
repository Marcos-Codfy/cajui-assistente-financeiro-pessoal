import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../reminders/reminder_household.dart';
import '../support/household.dart';

const _october = BudgetMonth(2026, 10);

Entry _spend(
  int reais,
  LocalDate on,
  String id, {
  String category = 'groceries',
}) => spend(reais * 100, category: category, on: on, id: id);

Entry _paid(int reais, LocalDate on) =>
    spend(reais * 100, category: 'utilities', on: on, id: 'pay-${on.month}');

BillPayment _pays(Entry entry) => BillPayment(
  entryId: entry.id,
  billId: 'Luz',
  month: entry.occurredOn.budgetMonth,
);

Finances _home(
  List<Entry> entries, {
  bool withBills = false,
  List<Entry> paid = const [],
}) => Finances(
  categories: householdCategories,
  plans: withBills ? [reminderPlan()] : const [],
  entries: [...entries, ...paid],
  money: MoneyFacts(billPayments: [for (final entry in paid) _pays(entry)]),
);

void main() {
  group('RN-1205 · o relatório de um mês', () {
    test('o mês de hoje vai até hoje; o que fechou vai inteiro', () {
      final home = _home([_spend(90, reminderToday, 'a')]);
      final now = MonthReport.of(home, _october, today: reminderToday);
      expect(now.period.range.end, reminderToday);
      expect(now.isCurrent, isTrue);

      final past = MonthReport.of(
        home,
        _october.previous,
        today: reminderToday,
      );
      expect(past.period.range.end, LocalDate(2026, 9, 30));
      expect(past.isCurrent, isFalse);
      expect(past.pace, isNull);
      expect(past.isEmpty, isTrue);
      expect(past.heaviestWeek, isNull);
    });

    test('as semanas cobrem o mês sem repetir dia, e somam o gasto', () {
      final report = MonthReport.of(
        _home([
          _spend(10, LocalDate(2026, 10, 1), 'a'),
          _spend(20, LocalDate(2026, 10, 7), 'b'),
          _spend(40, LocalDate(2026, 10, 8), 'c'),
          _spend(5, LocalDate(2026, 10, 31), 'd'),
        ]),
        _october,
        today: LocalDate(2026, 11, 3),
      );
      expect(
        [for (final week in report.weeks) week.spent.cents],
        [3000, 4000, 0, 0, 500],
      );
      expect(report.weeks.last.days.end, LocalDate(2026, 10, 31));
      expect(report.heaviestWeek!.days.start, LocalDate(2026, 10, 8));
      final total = report.weeks.fold(
        Money.zero,
        (sum, week) => sum + week.spent,
      );
      expect(total, report.period.spent.cash);
    });
  });

  group('RN-1208 · avisos com iniciativa', () {
    List<HeadsUp> at(
      LocalDate day, {
      List<Entry> paid = const [],
      List<CreditCard> cards = const [],
      bool withBills = false,
    }) => HeadsUp.of(
      _home(const [], paid: paid, withBills: withBills),
      cards: cards,
      today: day,
    );

    test('a fatura avisa na véspera e no dia em que fecha, e não antes', () {
      expect(at(LocalDate(2026, 10, 23), cards: [nubank]), isEmpty);
      final eve = at(LocalDate(2026, 10, 24), cards: [nubank]).single;
      expect(eve.kind, HeadsUpKind.cardCloses);
      expect(eve.on, LocalDate(2026, 10, 25));
      expect(at(LocalDate(2026, 10, 25), cards: [nubank]), hasLength(1));
      expect(at(LocalDate(2026, 10, 26), cards: [nubank]), isEmpty);
    });

    test('no máximo dois, e a conta que vence vem primeiro', () {
      final found = at(
        LocalDate(2026, 10, 24),
        withBills: true,
        cards: [nubank],
      );
      expect(found, hasLength(HeadsUp.most));
      expect(found.first.kind, HeadsUpKind.billDue);
    });

    test('a conta que veio bem mais cara avisa quanto subiu; diferença '
        'pequena, não', () {
      HeadsUp? rise(int now) => at(
        LocalDate(2026, 10, 7),
        withBills: true,
        paid: [
          _paid(180, LocalDate(2026, 9, 15)),
          _paid(now, LocalDate(2026, 10, 6)),
        ],
      ).where((each) => each.kind == HeadsUpKind.billRose).firstOrNull;

      expect(rise(240)!.amount, const Money.fromCents(6000));
      expect(rise(240)!.name, 'Luz');
      expect(rise(195), isNull);
      expect(rise(120), isNull);
    });

    test('contas vencidas vêm num aviso só, com o total e todos os nomes', () {
      final day = LocalDate(2026, 10, 31);
      final home = _home(const [], withBills: true);
      final late = HeadsUp.of(home, cards: const [], today: day).single;
      final all = [late, ...late.others];
      final dated = home.moneyOn(day).open.where((bill) => bill.dueOn != null);

      expect(all.length, greaterThan(1));
      expect(all.map((each) => each.name), dated.map((bill) => bill.name));
      expect(late.keys.toSet(), hasLength(all.length));
      expect(
        late.amount!.cents,
        dated.fold<int>(0, (sum, bill) => sum + bill.open.cents),
      );
    });

    test('dispensar abre lugar para o próximo, e pagar uma conta não traz o '
        'aviso das outras de volta', () {
      final day = LocalDate(2026, 10, 24);
      List<HeadsUp> after(Iterable<String> dismissed) => HeadsUp.of(
        _home(const [], withBills: true),
        cards: [nubank],
        today: day,
        dismissed: dismissed,
      );
      final [bills, card] = after(const []);

      expect(after(bills.keys).map((each) => each.key), [card.key]);
      expect(after([...bills.keys, card.key]), isEmpty);
    });

    test('dispensado em outubro, o mesmo aviso volta em novembro', () {
      final october = at(LocalDate(2026, 10, 24), cards: [nubank]).single;
      final november = at(LocalDate(2026, 11, 24), cards: [nubank]).single;
      expect(october.key, isNot(november.key));
    });
  });
}
