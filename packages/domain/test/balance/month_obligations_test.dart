import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../reminders/reminder_household.dart';
import '../support/household.dart';

Money _brl(num reais) => Money.fromCents((reais * 100).round());

final _tenth = LocalDate(2026, 10, 10);

Entry _entry(int cents, String category, {String id = 'p1', LocalDate? on}) =>
    spend(cents, id: id, category: category, on: on ?? _tenth);

BillPayment _pays(String bill, String entry, [BudgetMonth month = october]) =>
    BillPayment(billId: bill, month: month, entryId: entry);

Map<String, Obligation> _of(Finances finances, [BudgetMonth month = october]) =>
    {for (final item in MonthObligations.of(finances, month)) item.name: item};

void main() {
  group('RN-1133 · só a pessoa diz que pagou', () {
    test('o gasto na categoria não paga a conta sozinho: fica a pagar, com a '
        'pergunta "é este?"', () {
      final rent = _of(
        reminderFinances(entries: [_entry(100000, 'rent')]),
      )['Aluguel']!;

      expect(rent.isPaid, isFalse);
      expect(rent.open, _brl(1000));
      expect(rent.likelyEntryId, 'p1');
    });

    test('marcada, sai do que falta pagar', () {
      final rent = _of(
        reminderFinances(
          entries: [_entry(100000, 'rent')],
          money: MoneyFacts(billPayments: [_pays('Aluguel', 'p1')]),
        ),
      )['Aluguel']!;

      expect(rent.isPaid, isTrue);
      expect(rent.open, Money.zero);
      expect(rent.likelyEntryId, isNull);
    });

    test('cancelar o lançamento desfaz o pagamento', () {
      final rent = _of(
        reminderFinances(
          money: MoneyFacts(billPayments: [_pays('Aluguel', 'cancelado')]),
        ),
      )['Aluguel']!;

      expect(rent.isPaid, isFalse);
    });

    test('a luz que veio mais barata está paga, sem deixar resto', () {
      final light = _of(
        reminderFinances(
          entries: [_entry(15000, 'utilities')],
          money: MoneyFacts(billPayments: [_pays('Luz', 'p1')]),
        ),
      )['Luz']!;

      expect((light.isPaid, light.open), (true, Money.zero));
      expect(light.paidAmount, _brl(150));
    });

    test('a conta de outubro paga em novembro é a de outubro', () {
      final finances = reminderFinances(
        entries: [_entry(100000, 'rent', on: LocalDate(2026, 11, 2))],
        money: MoneyFacts(billPayments: [_pays('Aluguel', 'p1')]),
      );

      expect(_of(finances)['Aluguel']!.isPaid, isTrue);
      expect(
        _of(finances, const BudgetMonth(2026, 11))['Aluguel']!.isPaid,
        isFalse,
      );
    });
  });

  group('RN-1134 · o que entra na lista', () {
    test('contas e assinaturas; nem dia a dia, nem a paga no cartão', () {
      final names = _of(reminderFinances(money: MoneyFacts(cards: [nubank])))
          .keys;

      expect(names, containsAll(['Aluguel', 'Luz', 'Streaming', 'Nuvem']));
      expect(names, isNot(contains('Transporte')));
      expect(names, isNot(contains('Música')));
    });

    test('por vencimento, e a sem dia no fim', () {
      final list = MonthObligations.of(reminderFinances(), october);

      expect(list.first.dueOn, _tenth);
      expect(list.last.dueOn, isNull);
    });

    test('a fatura entra pelo que falta dela', () {
      final finances = reminderFinances(
        entries: [onCard(30000, on: LocalDate(2026, 10, 1))],
        money: MoneyFacts(
          cards: [nubank],
          settlements: [
            Settlement(
              id: 's1',
              cardId: nubank.id,
              dueMonth: const BudgetMonth(2026, 11),
              amount: _brl(100),
              paidOn: LocalDate(2026, 11, 3),
            ),
          ],
        ),
      );
      final statement = _of(
        finances,
        const BudgetMonth(2026, 11),
      )['Fatura Cartão Nubank']!;

      expect(statement.open, _brl(200));
      expect(statement.isPaid, isFalse);
    });

    test('a parcela paga por um lançamento ligado conta no mês dele, mesmo com '
        'parcelas atrasadas para trás', () {
      final late = Debt.create(
        id: 'atrasada',
        creditor: 'Loja',
        kind: DebtKind.informal,
        installmentAmount: _brl(120),
        totalInstallments: 10,
        paidInstallments: 1,
        dueDay: 10,
        firstMonth: const BudgetMonth(2026, 7),
      ).valueOrNull!;
      Finances paying(Map<String, String> links) => reminderFinances(
        debts: [late],
        entries: [_entry(12000, 'interest-and-fees')],
        money: MoneyFacts(debtPayments: links),
      );

      expect(_of(paying(const {}))['Loja']!.isPaid, isFalse);
      expect(_of(paying(const {}))['Loja']!.likelyEntryId, 'p1');
      expect(_of(paying(const {'p1': 'atrasada'}))['Loja']!.isPaid, isTrue);
      final linked = reminderFinances(
        debts: [late],
        entries: [_entry(12000, 'interest-and-fees')],
        money: MoneyFacts(billPayments: [_pays('atrasada', 'p1')]),
      );
      expect(_of(linked)['Loja']!.isPaid, isTrue);
    });

    test('o dízimo é do que entrou, e não do salário esperado', () {
      IncomeReceipt receipt(String id, num reais) => IncomeReceipt(
        id: id,
        tender: Tender.cash,
        amount: _brl(reais),
        receivedOn: LocalDate(2026, 10, 5),
      );

      expect(_of(household())['Dízimo'], isNull);
      expect(
        _of(household(receipts: [receipt('r1', 1000)]))['Dízimo']!.open,
        _brl(100),
      );
      // Pagou 100 e depois entraram mais 500: faltam 50.
      final more = household(
        receipts: [receipt('r1', 1000), receipt('r2', 500)],
        entries: [_entry(10000, 'transport')],
        money: MoneyFacts(billPayments: [_pays(BillPayment.titheId, 'p1')]),
      );
      expect(_of(more)['Dízimo']!.open, _brl(50));
    });
  });

  group('RN-1135 · "é este o pagamento?"', () {
    test('valor longe do previsto não é sugerido', () {
      final light = _of(
        reminderFinances(entries: [_entry(12000, 'utilities')]),
      )['Luz']!;

      expect(light.likelyEntryId, isNull);
    });

    test('o mesmo lançamento não serve a duas contas', () {
      final items = MonthObligations.of(
        reminderFinances(entries: [_entry(8500, 'utilities')]),
        october,
      );

      expect(items.where((i) => i.likelyEntryId == 'p1'), hasLength(1));
    });

    test('o que já pagou outra conta não é sugerido de novo', () {
      final items = _of(
        reminderFinances(
          entries: [_entry(8500, 'utilities')],
          money: MoneyFacts(billPayments: [_pays('Internet', 'p1')]),
        ),
      );

      expect(items['Água']!.likelyEntryId, isNull);
    });

    test('compra no crédito não é sugerida: ela não saiu da conta', () {
      final rent = spend(
        100000,
        category: 'rent',
        on: _tenth,
        line: PaymentLine(
          paymentMethodId: nubank.id,
          kind: PaymentMethodKind.creditCard,
          amount: _brl(1000),
        ),
      );

      expect(
        _of(reminderFinances(entries: [rent]))['Aluguel']!.likelyEntryId,
        isNull,
      );
    });
  });

  group('RN-1136 · tenho, falta pagar e quanto fica', () {
    BalanceAnchor informed(num reais, LocalDate on) => BalanceAnchor(
      amount: _brl(reais),
      on: on,
      definedAt: DateTime.utc(on.year, on.month, on.day, 12),
    );

    test('pagar a conta tira do saldo e do que falta, e o que fica depois não '
        'muda', () {
      MoneyNow now({required bool paid}) => reminderFinances(
        debts: const [],
        entries: [if (paid) _entry(100000, 'rent')],
        money: MoneyFacts(
          anchor: informed(2000, LocalDate(2026, 10, 1)),
          billPayments: [if (paid) _pays('Aluguel', 'p1')],
        ),
      ).moneyOn(_tenth);

      final (before, after) = (now(paid: false), now(paid: true));
      expect(before.balance.amount, _brl(2000));
      expect(after.balance.amount, _brl(1000));
      expect(before.toPay - after.toPay, _brl(1000));
      expect(after.afterBills, before.afterBills);
    });

    test('a conta do mês passado que venceu depois do saldo informado continua '
        'cobrando; a de antes, não', () {
      List<String> late(LocalDate anchor) => [
        for (final item in reminderFinances(
          debts: const [],
          money: MoneyFacts(anchor: informed(2000, anchor)),
        ).moneyOn(LocalDate(2026, 11, 1)).late)
          item.name,
      ];

      expect(late(LocalDate(2026, 10, 12)), [
        'Música',
        'Nuvem',
        'Luz',
        'Internet',
      ]);
      expect(late(LocalDate(2026, 11, 1)), isEmpty);
    });

    test('o salário que falta cair vira aviso, nunca saldo; e a situação '
        'depende dele', () {
      MoneyNow now(num reais, {List<IncomeReceipt> receipts = const []}) =>
          Finances(
            categories: householdCategories,
            plans: [reminderPlan()],
            receipts: receipts,
            money: MoneyFacts(anchor: informed(reais, LocalDate(2026, 10, 7))),
          ).moneyOn(reminderToday);

      expect(now(5000).mood, MoneyMood.calm);
      expect(now(100).expectedIncome, _brl(3300));
      expect(now(100).balance.amount, _brl(100));
      expect(now(100).mood, MoneyMood.attention);
      expect(now(-4000).mood, MoneyMood.tight);
      final salary = IncomeReceipt(
        id: 's',
        tender: Tender.cash,
        amount: _brl(1800),
        receivedOn: LocalDate(2026, 10, 5),
      );
      expect(now(100, receipts: [salary]).expectedIncome, _brl(1500));
    });
  });
}
