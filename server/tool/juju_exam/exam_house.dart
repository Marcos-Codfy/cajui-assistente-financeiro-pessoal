import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';

/// A casa inventada da prova, em 20 de dezembro de 2026. Nenhum número é de
/// verdade.
///
/// Saldo: 500,00 informados no dia 1, mais 3.300,00 de salário, menos
/// 1.948,40 pagos = R$ 1.851,60. Falta pagar 310,00: internet (vencida no
/// dia 15), luz (dia 22) e streaming.
abstract final class ExamHouse {
  /// O dia da prova.
  static final LocalDate today = LocalDate(2026, 12, 20);

  /// Os pedidos que montam a casa, na ordem.
  static List<(String path, Map<String, Object?> body)> get requests => [
    for (final (id, name, block) in _categories)
      (
        '/v1/categories',
        {
          'id': id,
          'name': name,
          'block': block,
          'groupId': block,
          'voucherEligible': id == 'groceries' || id == 'eating-out',
        },
      ),
    ('/v1/facts', _fact('plano', DeviceFact.budgetDefined, _plan)),
    ('/v1/facts', _fact('divida', DeviceFact.debtDefined, _debt)),
    ('/v1/facts', _money(_balance)),
    for (final (id, cents) in const [('ana', 180000), ('beto', 150000)])
      ('/v1/income', IncomeCodec.encode(_salary(id, cents))),
    for (final (id, what, cents, category, on, method) in _entries)
      ('/v1/entries', _entry(id, what, cents, category, on, method)),
    ('/v1/facts', _money(_paid('aluguel', 'e1'))),
    ('/v1/facts', _money(_paid('divida-1', 'e2'))),
  ];

  static const _categories = [
    ('housing', 'Moradia', 'fixed'),
    ('utilities', 'Água, luz e internet', 'fixed'),
    ('fixed-other', 'Outras contas', 'fixed'),
    ('subscriptions', 'Assinaturas', 'subscription'),
    ('groceries', 'Mercado', 'variable'),
    ('eating-out', 'Delivery e lanches', 'variable'),
    ('transport', 'Transporte', 'variable'),
    ('health', 'Farmácia', 'variable'),
    ('leisure', 'Lazer', 'variable'),
    ('debt-installment', 'Parcela de dívida', 'debt'),
  ];

  static const _entries = [
    ('e1', 'Aluguel', 100000, 'housing', '2026-12-10', 'pix'),
    ('e2', 'Banco do bairro', 21200, 'debt-installment', '2026-12-10', 'pix'),
    ('e3', 'Mercado Boa Compra', 32000, 'groceries', '2026-12-07', 'pix'),
    ('e4', 'Mercado Boa Compra', 15050, 'groceries', '2026-12-14', 'debit'),
    ('e5', 'Pizzaria', 6000, 'eating-out', '2026-12-12', 'pix'),
    ('e6', 'Hamburgueria', 8500, 'eating-out', '2026-12-18', 'pix'),
    ('e7', 'Açaí', 4500, 'eating-out', '2026-12-19', 'pix'),
    ('e8', 'Recarga do ônibus', 4000, 'transport', '2026-12-08', 'pix'),
    ('e9', 'Farmácia Central', 3590, 'health', '2026-12-17', 'debit'),
    ('e10', 'Mercado do vale', 20000, 'groceries', '2026-12-09', 'voucher'),
    ('n1', 'Mercado Boa Compra', 40000, 'groceries', '2026-11-08', 'pix'),
    ('n2', 'Pizzaria', 5000, 'eating-out', '2026-11-15', 'pix'),
    ('n3', 'Recarga do ônibus', 4500, 'transport', '2026-11-10', 'pix'),
    ('n4', 'Farmácia Central', 3000, 'health', '2026-11-12', 'pix'),
  ];

  static const _kinds = {
    'pix': 'pix',
    'debit': 'debit',
    'voucher': 'mealVoucher',
  };

  static Map<String, Object?> _entry(
    String id,
    String what,
    int cents,
    String category,
    String on,
    String method,
  ) => {
    'id': id,
    'description': what,
    'amountCents': cents,
    'occurredOn': on,
    'categoryId': category,
    'paymentLines': [
      {'paymentMethodId': method, 'kind': _kinds[method], 'amountCents': cents},
    ],
  };

  static Map<String, Object?> _fact(
    String id,
    String type,
    Map<String, Object?> payload,
  ) => {'id': id, 'type': type, 'payload': payload};

  static Map<String, Object?> _money(MoneyFact fact) =>
      _fact(fact.id, MoneyFactCodec.typeOf(fact), MoneyFactCodec.encode(fact));

  static MoneyFact get _balance => BalanceInformed(
    BalanceAnchor(
      amount: const Money.fromCents(50000),
      on: LocalDate(2026, 12, 1),
      definedAt: DateTime.utc(2026, 12, 1, 12),
    ),
  );

  static MoneyFact _paid(String bill, String entry) => BillLinked(
    BillPayment(
      billId: bill,
      month: const BudgetMonth(2026, 12),
      entryId: entry,
      isOwn: true,
    ),
    definedAt: DateTime.utc(2026, 12, 10, 12),
  );

  static IncomeReceipt _salary(String id, int cents) => IncomeReceipt(
    id: 'salario-$id',
    sourceId: id,
    tender: Tender.cash,
    amount: Money.fromCents(cents),
    receivedOn: LocalDate(2026, 12, 5),
  );

  static IncomeSource _source(String id, int cents) => IncomeSource(
    id: id,
    name: 'Salário $id',
    tender: Tender.cash,
    expectedAmount: Money.fromCents(cents),
    expectedDay: 5,
  );

  static Map<String, Object?> get _plan => BudgetPlanCodec.encode(
    BudgetPlan(
      salaries: [_source('ana', 180000), _source('beto', 150000)],
      voucher: const Money.fromCents(50000),
      definedAt: DateTime.utc(2026, 12),
      lines: [
        _line('aluguel', 'Aluguel', 100000, 'housing', 10),
        _line('luz', 'Luz', 18000, 'utilities', 22),
        _line('internet', 'Internet', 9000, 'utilities', 15),
        _line('streaming', 'Streaming', 4000, 'subscriptions', 28),
      ],
    ),
  );

  static BudgetLine _line(
    String id,
    String name,
    int cents,
    String category,
    int due,
  ) => BudgetLine.create(
    id: id,
    name: name,
    amount: Money.fromCents(cents),
    group: category == 'subscriptions'
        ? LineGroup.subscription
        : LineGroup.fixedBill,
    categoryId: category,
    dueDay: due,
  ).valueOrNull!;

  static const Map<String, Object?> _debt = {
    'id': 'divida-1',
    'creditor': 'Banco do bairro',
    'kind': 'loan',
    'installmentCents': 21200,
    'totalInstallments': 12,
    'paidInstallments': 0,
    'dueDay': 10,
    'firstMonth': '2026-12',
    'cardId': null,
    'payoffCents': null,
    'payoffQuotedOn': null,
  };
}
