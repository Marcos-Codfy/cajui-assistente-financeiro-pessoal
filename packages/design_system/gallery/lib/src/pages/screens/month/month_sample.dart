import 'package:gallery/src/pages/screens/month/month_group.dart';

/// Uma categoria do mês: o previsto e o já gasto.
typedef MonthItem = ({String name, int planned, int spent});

/// Uma conta com dia, na linha do tempo dos vencimentos.
typedef MonthBill = ({String name, int day, int cents, bool paid});

/// Uma linha da conta do mês: o que entrou ou saiu, e quando.
typedef MonthLine = ({String name, String when, int cents});

/// Um mês inventado, com as contas que o domínio faz no app refeitas aqui: a
/// gallery não depende do domínio, mas os números de uma página precisam
/// fechar com os das outras.
///
/// Outubro é o mesmo mês do Início: entraram R$ 4.200,00 e saíram
/// R$ 2.123,00 em dinheiro; o vale pagou mais R$ 385,20 de mercado.
class MonthSample {
  /// Cria o mês.
  const new({
    required this.income,
    required this.voucher,
    required this.items,
    this.voucherSpent = 0,
    this.debt = 0,
    this.tithe = 0,
    this.bills = const [],
    this.cameIn = const [],
    this.toPay = 0,
  });

  /// O que entrou em dinheiro. Zero quando nada foi registrado.
  final int income;

  /// O vale alimentação: outra moeda, que só paga comida (RN-111).
  final int voucher;

  /// A parte do gasto que o vale pagou.
  final int voucherSpent;

  /// As categorias de cada grupo, menos as dívidas, que vêm cadastradas.
  final Map<MonthGroup, List<MonthItem>> items;

  /// As parcelas de dívida previstas para o mês, ainda não pagas.
  final int debt;

  /// O dízimo previsto; zero quando não há.
  final int tithe;

  /// As contas com dia.
  final List<MonthBill> bills;

  /// O que entrou, linha por linha.
  final List<MonthLine> cameIn;

  /// O que ainda está em aberto.
  final int toPay;

  /// O que já foi gasto no grupo [group].
  int spentOf(MonthGroup group) =>
      (items[group] ?? const []).fold(0, (sum, item) => sum + item.spent);

  /// O previsto do grupo [group].
  int plannedOf(MonthGroup group) => group == MonthGroup.debt
      ? debt
      : (items[group] ?? const []).fold(0, (sum, item) => sum + item.planned);

  /// As categorias de [group] que saíram da conta. O vale paga o mercado, e
  /// essa parte não saiu do dinheiro.
  List<MonthItem> cashItemsOf(MonthGroup group) => [
    for (final item in items[group] ?? const <MonthItem>[])
      if (_cash(item) > 0)
        (name: item.name, planned: item.planned, spent: _cash(item)),
  ];

  int _cash(MonthItem item) =>
      item.spent - (item.name == 'Mercado' ? voucherSpent : 0);

  /// O que saiu da conta no grupo [group].
  int cashOf(MonthGroup group) =>
      cashItemsOf(group).fold(0, (sum, item) => sum + item.spent);

  /// O que saiu da conta, linha por linha.
  List<MonthLine> get cashOut => [
    for (final group in MonthGroup.values)
      for (final item in cashItemsOf(group))
        (name: item.name, when: group.title, cents: item.spent),
  ];

  /// Tudo o que foi gasto, em dinheiro e no vale.
  int get totalSpent =>
      MonthGroup.values.fold(0, (sum, group) => sum + spentOf(group));

  /// O que saiu da conta: o gasto menos o que o vale pagou.
  int get wentOut => totalSpent - voucherSpent;

  /// O que entrou menos o que saiu.
  int get result => income - wentOut;

  static const List<MonthItem> _variable = [
    (name: 'Mercado', planned: 70000, spent: 74230),
    (name: 'Transporte', planned: 30000, spent: 18200),
    (name: 'Lazer', planned: 20000, spent: 12500),
    (name: 'Farmácia', planned: 15000, spent: 17160),
  ];

  static const List<MonthItem> _fixed = [
    (name: 'Aluguel', planned: 110000, spent: 110000),
    (name: 'Luz', planned: 18000, spent: 16540),
    (name: 'Internet', planned: 9990, spent: 0),
  ];

  static const List<MonthItem> _subscriptions = [
    (name: 'Streaming', planned: 3990, spent: 0),
    (name: 'Música', planned: 2190, spent: 2190),
  ];

  static const List<MonthBill> _bills = [
    (name: 'Música', day: 3, cents: 2190, paid: true),
    (name: 'Aluguel', day: 5, cents: 110000, paid: true),
    (name: 'Luz', day: 8, cents: 18000, paid: true),
    (name: 'Internet', day: 15, cents: 9990, paid: false),
    (name: 'Streaming', day: 22, cents: 3990, paid: false),
  ];

  static const List<MonthLine> _income = [
    (name: 'Meu salário', when: 'dia 5', cents: 370000),
    (name: 'Freela', when: 'dia 12', cents: 50000),
  ];

  /// Outubro.
  static const october = MonthSample(
    income: 420000,
    voucher: 60000,
    voucherSpent: 38520,
    items: {
      MonthGroup.fixed: _fixed,
      MonthGroup.subscription: _subscriptions,
      MonthGroup.variable: _variable,
    },
    debt: 21200,
    tithe: 42000,
    bills: _bills,
    cameIn: _income,
    toPay: 77180,
  );

  /// Um mês em que o conserto do carro fez sair mais do que entrou.
  static const tight = MonthSample(
    income: 420000,
    voucher: 60000,
    voucherSpent: 38520,
    items: {
      MonthGroup.fixed: _fixed,
      MonthGroup.subscription: _subscriptions,
      MonthGroup.variable: [
        ..._variable,
        (name: 'Carro', planned: 0, spent: 240640),
      ],
    },
    debt: 21200,
    tithe: 42000,
    bills: _bills,
    cameIn: _income,
    toPay: 77180,
  );

  /// Os primeiros dias de uso, sem plano: só os R$ 342,50 que já saíram.
  static const noPlan = MonthSample(
    income: 0,
    voucher: 0,
    items: {
      MonthGroup.variable: [
        (name: 'Mercado', planned: 0, spent: 22250),
        (name: 'Transporte', planned: 0, spent: 12000),
      ],
    },
  );

  /// O primeiro dia do mês, antes de qualquer lançamento.
  static const fresh = MonthSample(income: 0, voucher: 0, items: {});
}
