import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _december = BudgetMonth(2026, 12);
LocalDate _day(int day) => LocalDate(2026, 12, day);
Money _brl(int reais) => Money.fromCents(reais * 100);

const _categories = {
  'rent': Category(
    id: 'rent',
    name: 'Aluguel',
    block: Block.fixed,
    groupId: 'housing',
  ),
  'groceries': Category(
    id: 'groceries',
    name: 'Mercado',
    block: Block.variable,
    groupId: 'food',
    voucherEligible: true,
  ),
  'eating-out': Category(
    id: 'eating-out',
    name: 'Restaurante',
    block: Block.variable,
    groupId: 'food',
  ),
};

final CreditCard _card = CreditCard.create(
  id: 'c1',
  name: 'Roxo',
  closingDay: 14,
  dueDay: 21,
).valueOrNull!;

Entry _entry(
  String id,
  String category,
  int reais, {
  String method = 'pix',
  LocalDate? on,
}) => Entry.create(
  id: id,
  description: 'Loja $id',
  amount: _brl(reais),
  occurredOn: on ?? _day(5),
  category: _categories[category]!,
  paymentLines: [
    PaymentLine(
      paymentMethodId: method,
      kind: switch (method) {
        'c1' => PaymentMethodKind.creditCard,
        'voucher' => PaymentMethodKind.mealVoucher,
        _ => PaymentMethodKind.pix,
      },
      amount: _brl(reais),
    ),
  ],
  today: _day(23),
).valueOrNull!;

MonthFlow _flow({
  List<Entry> entries = const [],
  int? paid,
  List<Debt> debts = const [],
  List<MoneyFact> facts = const [],
}) => MonthFlow.of(
  Finances(
    categories: _categories,
    plans: const [],
    entries: entries,
    debts: debts,
    money: MoneyFacts.of(
      facts,
      cards: [_card],
      settlements: [
        if (paid != null)
          Settlement(
            id: 's1',
            cardId: 'c1',
            dueMonth: _december,
            amount: _brl(paid),
            paidOn: _day(21),
          ),
      ],
      debtPayments: const {},
    ),
  ),
  _december,
);

void main() {
  test('RN-1160 · compra no crédito só aparece quando a fatura é paga', () {
    final market = _entry('m', 'groceries', 200, method: 'c1');

    expect(_flow(entries: [market]).totalOut, Money.zero);
    final settled = _flow(entries: [market], paid: 200);
    expect(settled.spentOn(FlowGroup.groceries), _brl(200));
    expect(settled.wentOut.single.name, 'Fatura Roxo');
  });

  test('RN-1160 · o vale não é dinheiro e fica fora', () {
    expect(
      _flow(entries: [_entry('v', 'groceries', 80, method: 'voucher')])
          .totalOut,
      Money.zero,
    );
  });

  test('RN-1160 · restaurante é dia a dia, com o nome do tipo de gasto', () {
    final flow = _flow(
      entries: [_entry('a', 'eating-out', 30), _entry('b', 'eating-out', 20)],
    );

    expect(flow.partsOf(FlowGroup.daily).single, (
      group: FlowGroup.daily,
      name: 'Restaurante',
      amount: _brl(50),
    ));
    expect(flow.spentOn(FlowGroup.groceries), Money.zero);
  });

  test('RN-1160 · fatura paga em parte se divide e a soma é o valor pago', () {
    final flow = _flow(
      entries: [
        _entry('m', 'groceries', 200, method: 'c1'),
        _entry('e', 'eating-out', 100, method: 'c1'),
      ],
      paid: 100,
    );
    final parts = flow.wentOut.single.parts;

    expect(parts.fold(Money.zero, (sum, part) => sum + part.amount), _brl(100));
    expect(flow.spentOn(FlowGroup.groceries), const Money.fromCents(6667));
    expect(flow.spentOn(FlowGroup.daily), const Money.fromCents(3333));
  });

  test('RN-1160 · o que passa das compras lançadas fica sem detalhe', () {
    final flow = _flow(
      entries: [_entry('m', 'groceries', 200, method: 'c1')],
      paid: 250,
    );

    expect(flow.spentOn(FlowGroup.cardUndetailed), _brl(50));
    expect(_flow(paid: 90).spentOn(FlowGroup.cardUndetailed), _brl(90));
  });

  test('RN-351 · a parcela que começou antes do app entra em dívidas', () {
    final tv = CardInstallmentInProgress.create(
      id: 'tv',
      card: _card,
      description: 'TV',
      amount: _brl(120),
      total: 10,
      nextNumber: 4,
      today: _day(5),
    ).valueOrNull!;

    expect(
      _flow(debts: [tv], paid: 120).partsOf(FlowGroup.debt).single.name,
      'TV',
    );
  });

  test('RN-350 · apagar o cartão não apaga o nome da fatura já paga', () {
    final flow = _flow(
      entries: [_entry('m', 'groceries', 200, method: 'c1')],
      paid: 200,
      facts: [
        ItemRetired(
          kind: RetiredKind.card,
          itemId: 'c1',
          definedAt: DateTime.utc(2026, 12, 22),
        ),
      ],
    );

    expect(flow.wentOut.single.name, 'Fatura Roxo');
    expect(flow.spentOn(FlowGroup.groceries), _brl(200));
  });

  test('os totais da conta são os mesmos do saldo', () {
    final finances = Finances(
      categories: _categories,
      plans: const [],
      entries: [
        _entry('r', 'rent', 900),
        _entry('m', 'groceries', 200, method: 'c1'),
      ],
      receipts: [
        IncomeReceipt(
          id: 'i',
          amount: _brl(3000),
          receivedOn: _day(5),
          tender: Tender.cash,
        ),
      ],
      money: MoneyFacts(
        settlements: [
          Settlement(
            id: 's1',
            cardId: 'c1',
            dueMonth: _december,
            amount: _brl(150),
            paidOn: _day(21),
          ),
        ],
        cards: [_card],
        everyCard: [_card],
        deposits: [
          GoalDeposit(id: 'g', goalId: 'x', amount: _brl(100), on: _day(6)),
          GoalDeposit(id: 'h', goalId: 'x', amount: -_brl(40), on: _day(7)),
        ],
      ),
    );
    final record = finances.recordOf(_december);
    final flow = MonthFlow.of(finances, _december);

    expect((flow.totalIn, flow.totalOut), (record.cameIn, record.wentOut));
    expect(
      FlowGroup.values.fold(
        Money.zero,
        (sum, group) => sum + flow.spentOn(group),
      ),
      record.wentOut,
    );
  });
}
