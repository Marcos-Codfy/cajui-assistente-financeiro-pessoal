import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart' show card, credit;
import '../support/household.dart';

/// A aba "Resumo" da planilha nova (06/12/2026): o mês explicado com os
/// números da casa inventada. Nada aqui é dado de ninguém.
void main() {
  Entry buy(
    int cents,
    String id,
    String category,
    int day, {
    String? description,
  }) {
    final entry = spend(
      cents,
      id: id,
      category: category,
      on: LocalDate(2026, 10, day),
    );
    if (description == null) return entry;
    return Entry.create(
      id: id,
      description: description,
      amount: entry.amount,
      occurredOn: entry.occurredOn,
      category: householdCategories[category]!,
      paymentLines: entry.paymentLines,
      today: LocalDate(2026, 12, 31),
    ).valueOrNull!;
  }

  MonthInsights insightsOf(List<Entry> entries) {
    final finances = household(entries: entries);
    return MonthExport.of(
      month: october,
      budget: finances.budgetFor(october),
      entries: entries,
      reversals: const [],
      categories: householdCategories,
      methodName: (id) => id == 'pix' ? 'Pix' : id,
      record: finances.recordOf(october),
      toPay: Money.zero,
      planLines: householdPlan().lines,
    ).insights;
  }

  final entries = [
    buy(30000, 'm1', 'groceries', 2, description: 'Mercado Bom Preço'),
    buy(20000, 'm2', 'groceries', 9, description: 'Mercado Bom Preço'),
    buy(8000, 't1', 'transport', 10, description: 'Posto Ipê'),
    buy(2000, 'f1', 'health', 30, description: 'Farmácia Central'),
  ];

  test('para onde foi o dinheiro: categorias da que mais levou para a que '
      'menos, com a fatia de cada uma', () {
    final ranking = insightsOf(entries).categories;

    expect(
      [for (final c in ranking) c.name],
      ['Mercado', 'Transporte', 'Farmácia'],
    );
    // 500 de 600 gastos: 83%; 80 de 600: 13%; 20 de 600: 3%.
    expect([for (final c in ranking) c.share], [83, 13, 3]);
    expect(ranking.first.voucher, Money.zero, reason: 'vale à parte');
  });

  test('contas fixas e assinaturas com o nome da linha do plano e quanto '
      'levam da renda', () {
    final insights = insightsOf(entries);

    expect(
      [for (final s in insights.subscriptions) s.name],
      ['Streaming', 'Música'],
    );
    expect(
      [for (final f in insights.fixedBills) f.name],
      ['Aluguel', 'Energia', 'Internet'],
    );
    // Renda de R$ 3.300: aluguel 1.000 é 30%; assinaturas 60 são 2%.
    expect(insights.fixedBills.first.ofIncome, 30);
    expect(insights.subscriptionsPercent, 2);
    expect(insights.fixedPercent, 38);
  });

  test('onde mais gastou: o mesmo lugar junta as vezes', () {
    final places = insightsOf(entries).places;

    expect(places.first.name, 'Mercado Bom Preço');
    expect(places.first.times, 2);
    expect(places.first.cash, const Money.fromCents(50000));
    expect(places, hasLength(3));
  });

  test('semana a semana: de 7 em 7 dias, e a última fica com o resto do '
      'mês', () {
    final weeks = insightsOf(entries).weeks;

    expect(
      [for (final w in weeks) w.label],
      ['01 a 07', '08 a 14', '15 a 21', '22 a 28', '29 a 31'],
    );
    expect([for (final w in weeks) w.cash.cents], [30000, 28000, 0, 0, 2000]);
  });

  test('mês sem gasto: listas vazias, sem divisão por zero', () {
    final insights = insightsOf(const []);

    expect(insights.categories, isEmpty);
    expect(insights.places, isEmpty);
    expect(insights.subscriptions, hasLength(2));
  });

  test('auditoria · a compra parcelada não entra inteira no mês da compra: '
      'conta parcela a parcela, nas dívidas, como nas telas', () {
    final on = LocalDate(2026, 10, 15);
    final tv = Entry.create(
      id: 'tv',
      description: 'Loja de TV',
      amount: const Money.fromCents(120000),
      occurredOn: on,
      category: householdCategories['health']!,
      paymentLines: [credit(120000)],
      installmentPlan: InstallmentPlan.forPurchase(
        card: card,
        purchasedOn: on,
        principal: const Money.fromCents(120000),
        count: 12,
      ),
      today: LocalDate(2026, 12, 31),
    ).valueOrNull!;
    final insights = insightsOf([...entries, tv]);

    final pharmacy = insights.categories.firstWhere(
      (c) => c.name == 'Farmácia',
    );
    expect(
      pharmacy.cash,
      const Money.fromCents(2000),
      reason: r'os R$ 1.200 da TV não são gasto de outubro',
    );
    expect(insights.places.where((p) => p.name == tv.description), isEmpty);
    expect(insights.weeks[2].cash, Money.zero);
  });
}
