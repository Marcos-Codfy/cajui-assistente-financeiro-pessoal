import 'package:domain/domain.dart';
import 'package:test/test.dart';

final _today = LocalDate(2026, 12, 23);
Money _brl(int reais) => Money.fromCents(reais * 100);

const _streaming = Category(
  id: 'streaming',
  name: 'Assinaturas',
  block: Block.fixed,
  groupId: 'home',
);

final CreditCard _card = CreditCard.create(
  id: 'c1',
  name: 'Roxo',
  closingDay: 14,
  dueDay: 21,
).valueOrNull!;

final Debt _tv = CardInstallmentInProgress.create(
  id: 'tv',
  card: _card,
  description: 'TV',
  amount: _brl(120),
  total: 10,
  nextNumber: 4,
  today: _today,
).valueOrNull!;

Entry _purchase(int reais) => Entry.create(
  id: 'e$reais',
  description: 'Filmes',
  amount: _brl(reais),
  occurredOn: LocalDate(2026, 12, 20),
  category: _streaming,
  paymentLines: [
    PaymentLine(
      paymentMethodId: 'c1',
      kind: PaymentMethodKind.creditCard,
      amount: _brl(reais),
    ),
  ],
  today: _today,
).valueOrNull!;

CardStatementOutlook _outlook(List<Entry> entries) => CardStatementOutlook.of(
  StatementCycle.containing(_card, _today),
  finances: Finances(
    categories: const {'streaming': _streaming},
    plans: [
      BudgetPlan.empty.withLine(
        BudgetLine.create(
          id: 'filmes',
          name: 'Filmes',
          amount: _brl(50),
          group: LineGroup.subscription,
          categoryId: 'streaming',
          paymentMethodId: 'c1',
        ).valueOrNull!,
      ),
    ],
    entries: entries,
    debts: [_tv],
    money: MoneyFacts.of(
      const [],
      cards: [_card],
      settlements: const [],
      debtPayments: const {},
    ),
  ),
);

void main() {
  test('RN-352 · a próxima fatura separa compras, parcelas e o que ainda vai '
      'cair', () {
    final outlook = _outlook(const []);

    expect(outlook.purchases, isEmpty);
    expect(outlook.installments.single.number, 4);
    expect(outlook.installmentsTotal, _brl(120));
    expect(outlook.upcomingTotal, _brl(50));
  });

  test('RN-352 · a assinatura cobrada com valor um pouco diferente não conta '
      'duas vezes', () {
    final outlook = _outlook([_purchase(55)]);

    expect(outlook.purchasesTotal, _brl(55));
    expect(outlook.upcoming, isEmpty);
  });

  test('RN-352 · compra de valor bem diferente não é a cobrança dela', () {
    expect(_outlook([_purchase(90)]).upcomingTotal, _brl(50));
  });
}
