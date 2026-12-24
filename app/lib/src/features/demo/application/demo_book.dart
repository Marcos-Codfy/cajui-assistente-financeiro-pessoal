import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';

/// O livro inventado com que o app de demonstração nasce: a casa de Ana e
/// Beto, no mês corrente.
///
/// Tudo é fictício, e as datas saem do dia de hoje: quem abrir a demonstração
/// em qualquer mês vê um mês em andamento, com renda, contas, cartão, vale,
/// uma dívida e gastos — e não um app vazio.
abstract final class DemoBook {
  /// Os eventos do livro de demonstração, contados a partir de [today].
  static List<LedgerEvent> events(LocalDate today) {
    final month = today.budgetMonth;
    final start = DateTime.utc(month.year, month.month);
    LocalDate on(int day) =>
        LocalDate(month.year, month.month, day > today.day ? today.day : day);
    return [
      BudgetDefined(_plan(start)),
      HouseholdNamed(
        HouseholdNames(
          names: const ['Ana Ribeiro', 'Beto Ribeiro'],
          definedAt: start,
        ),
      ),
      CardDefined(
        id: 'demo-card-ipe',
        card: _card('card-ipe', 'Cartão Ipê', 'ipe-roxo'),
      ),
      CardDefined(
        id: 'demo-card-jabuti',
        card: _card('card-jabuti', 'Jabuti', 'buriti'),
      ),
      DebtDefined(id: 'demo-debt', debt: _debt(month)),
      ..._income(today, on),
      ..._entries(today, on),
    ];
  }

  static BudgetPlan _plan(DateTime start) => BudgetPlan(
    salaries: [
      _salary('ana', 'Ana', 320000, 5),
      _salary('beto', 'Beto', 240000, 6),
    ],
    voucher: const Money.fromCents(80000),
    lines: [
      _line('Aluguel', 140000, LineGroup.fixedBill, 'rent', day: 10),
      _line('Água, luz e internet', 30900, LineGroup.fixedBill, 'utilities'),
      _line('Assinaturas', 5590, LineGroup.subscription, 'subscriptions'),
      _line('Mercado', 110000, LineGroup.dayToDay, 'groceries'),
      _line('Padaria', 9000, LineGroup.dayToDay, 'bakery'),
      _line('Transporte', 30000, LineGroup.dayToDay, 'transport'),
      _line('Restaurante e lanche', 25000, LineGroup.dayToDay, 'eating-out'),
      _line('Saúde e farmácia', 15000, LineGroup.dayToDay, 'health'),
    ],
    definedAt: start,
  );

  static IncomeSource _salary(String id, String name, int cents, int day) =>
      IncomeSource(
        id: id,
        name: name,
        tender: Tender.cash,
        expectedAmount: Money.fromCents(cents),
        expectedDay: day,
      );

  static BudgetLine _line(
    String name,
    int cents,
    LineGroup group,
    String category, {
    int? day,
  }) => BudgetLine.create(
    id: name,
    name: name,
    amount: Money.fromCents(cents),
    group: group,
    categoryId: category,
    dueDay: day,
  ).valueOrNull!;

  static CreditCard _card(String id, String name, String skin) =>
      CreditCard.create(
        id: id,
        name: name,
        closingDay: 25,
        dueDay: 5,
        creditLimit: const Money.fromCents(400000),
        skin: skin,
      ).valueOrNull!;

  /// O empréstimo do Banco do bairro: 12 parcelas de R$ 212,00, cinco já
  /// pagas — é o que a Juju abate em "abati 200 do banco".
  static Debt _debt(BudgetMonth month) {
    var first = month;
    for (var back = 0; back < 5; back++) {
      first = first.previous;
    }
    return Debt.create(
      id: 'debt-bank',
      creditor: 'Banco do bairro',
      kind: DebtKind.loan,
      installmentAmount: const Money.fromCents(21200),
      totalInstallments: 12,
      paidInstallments: 5,
      dueDay: 10,
      firstMonth: first,
    ).valueOrNull!;
  }

  /// O vale cai no dia 1; o salário da Ana, no dia 5 — se o mês já chegou
  /// lá. O do Beto fica para a pessoa registrar, pela Juju ou pela tela.
  static List<LedgerEvent> _income(
    LocalDate today,
    LocalDate Function(int day) on,
  ) => [
    IncomeReceived(
      IncomeReceipt(
        id: 'demo-voucher',
        tender: Tender.mealVoucher,
        amount: const Money.fromCents(80000),
        receivedOn: on(1),
      ),
    ),
    if (today.day >= 5)
      IncomeReceived(
        IncomeReceipt(
          id: 'demo-salary-ana',
          sourceId: 'ana',
          tender: Tender.cash,
          amount: const Money.fromCents(320000),
          receivedOn: on(5),
        ),
      ),
  ];

  static List<LedgerEvent> _entries(
    LocalDate today,
    LocalDate Function(int day) on,
  ) {
    EntryRecorded spent(
      String id,
      String description,
      int cents,
      int day,
      String category, [
      String method = 'pix',
    ]) => _entry(today, (id, description, cents, on(day), category, method));
    return [
      spent('streaming', 'Streaming Plus', 5590, 2, 'subscriptions'),
      spent('market', 'Assaí Atacadista', 31240, 1, 'groceries'),
      spent('fair', 'Feira do sábado', 6200, 3, 'street-market', 'voucher'),
      spent('bakery', 'Padaria Boa Vista', 1850, 4, 'bakery'),
      spent('uber', 'Uber', 2310, 4, 'transport', 'debit'),
      spent('light', 'Conta de luz', 18240, 8, 'utilities', 'bank-slip'),
      spent('pharmacy', 'Drogaria São João', 3780, 9, 'health'),
      spent('butcher', 'Açougue Bom Corte', 9850, 10, 'butcher', 'voucher'),
      spent('sneakers', 'Tênis de corrida', 38990, 7, 'leisure', 'card-ipe'),
      spent('movies', 'Cinema', 6400, 11, 'leisure', 'card-jabuti'),
    ];
  }

  static EntryRecorded _entry(
    LocalDate today,
    (String, String, int, LocalDate, String, String) spent,
  ) {
    final (id, description, cents, day, category, method) = spent;
    final amount = Money.fromCents(cents);
    return EntryRecorded(
      Entry.create(
        id: 'demo-$id',
        description: description,
        amount: amount,
        occurredOn: day,
        category: DefaultCatalog.emptyBook.categoryOf(category),
        paymentLines: [
          PaymentLine(
            paymentMethodId: method,
            kind: _kinds[method] ?? PaymentMethodKind.creditCard,
            amount: amount,
          ),
        ],
        today: today,
      ).valueOrNull!,
    );
  }

  static const _kinds = <String, PaymentMethodKind>{
    'pix': PaymentMethodKind.pix,
    'debit': PaymentMethodKind.debit,
    'voucher': PaymentMethodKind.mealVoucher,
    'bank-slip': PaymentMethodKind.bankSlip,
  };
}
