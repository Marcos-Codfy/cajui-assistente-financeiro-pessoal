import 'dart:math' as math;

import 'package:gallery/src/pages/screens/month/month_group.dart';

/// Uma categoria do mês: o previsto e o já gasto.
typedef MonthItem = ({String name, int planned, int spent});

/// Uma conta com dia, na linha do tempo dos vencimentos.
typedef MonthBill = ({String name, int day, int cents, bool paid});

/// Um mês inventado, com as contas que o domínio faz no app (`MonthBudget`)
/// refeitas aqui: a gallery não depende do domínio, mas os números de uma
/// página precisam fechar com os das outras.
///
/// Outubro é o mesmo mês do Início: R$ 4.200,00 de renda, R$ 600,00 de vale
/// e R$ 3.487,60 saindo, o que deixa R$ 1.312,40 de sobra.
class MonthSample {
  /// Cria o mês.
  const new({
    required this.income,
    required this.voucher,
    required this.items,
    this.debt = 0,
    this.tithe = 0,
    this.bills = const [],
  });

  /// A renda em dinheiro. Zero quando nada foi cadastrado.
  final int income;

  /// O vale alimentação: outra moeda, que só cobre o mercado (RN-111).
  final int voucher;

  /// As categorias de cada grupo, menos as dívidas, que vêm cadastradas.
  final Map<MonthGroup, List<MonthItem>> items;

  /// As parcelas de dívida do mês.
  final int debt;

  /// O dízimo; zero quando não há.
  final int tithe;

  /// As contas com dia.
  final List<MonthBill> bills;

  /// Conta o maior entre o previsto e o gasto (RN-1005).
  static int counted(MonthItem item) => math.max(item.planned, item.spent);

  /// O total do grupo [group].
  int totalOf(MonthGroup group) => group == MonthGroup.debt
      ? debt
      : (items[group] ?? const []).fold(0, (sum, item) => sum + counted(item));

  /// Tudo o que sai no mês, em dinheiro e no vale.
  int get totalOut =>
      MonthGroup.values.fold(tithe, (sum, group) => sum + totalOf(group));

  /// O que o vale paga: o mercado, até o valor do vale.
  int get voucherCovered {
    final market = (items[MonthGroup.variable] ?? const [])
        .where((item) => item.name == 'Mercado')
        .fold(0, (sum, item) => sum + counted(item));
    return math.min(voucher, market);
  }

  /// O que precisa sair do bolso.
  int get outOfPocket => totalOut - voucherCovered;

  /// A sobra; negativa quando o mês não fecha.
  int get result => income - outOfPocket;

  /// Se o mês fecha.
  bool get closes => result >= 0;

  /// O quanto da renda já está gasto, em percentual inteiro. Nulo sem
  /// renda: proporção sobre zero não existe (RN-604).
  int? get spentPercent =>
      income == 0 ? null : (outOfPocket * 100 / income).round();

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

  /// Outubro, no verde.
  static const october = MonthSample(
    income: 420000,
    voucher: 60000,
    items: {
      MonthGroup.fixed: _fixed,
      MonthGroup.subscription: _subscriptions,
      MonthGroup.variable: _variable,
    },
    debt: 21200,
    tithe: 42000,
    bills: _bills,
  );

  /// O mesmo outubro com o conserto do carro: R$ 5.094,00 saindo, e faltam
  /// R$ 294,00 para fechar.
  static const tight = MonthSample(
    income: 420000,
    voucher: 60000,
    items: {
      MonthGroup.fixed: _fixed,
      MonthGroup.subscription: _subscriptions,
      MonthGroup.variable: [
        ..._variable,
        (name: 'Carro', planned: 0, spent: 160640),
      ],
    },
    debt: 21200,
    tithe: 42000,
    bills: _bills,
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
}
