import 'package:domain/src/budget/budget_line.dart';
import 'package:domain/src/budget/export_row.dart';
import 'package:domain/src/budget/month_budget.dart';
import 'package:domain/src/indicators/percent.dart';
import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Uma categoria no ranking do mês: o dinheiro e o vale gastos nela, à
/// parte (RN-111), e a fatia que ela leva do dinheiro gasto no mês.
typedef CategoryShare = ({
  String name,
  String group,
  Money cash,
  Money voucher,
  int? share,
});

/// Uma conta fixa ou assinatura e quanto ela leva da renda em dinheiro.
typedef IncomeShare = ({String name, Money amount, int? ofIncome});

/// Um lugar e quanto se gastou nele, com dinheiro e vale à parte (RN-111).
typedef PlaceTotal = ({String name, int times, Money cash, Money voucher});

/// Uma forma de pagamento e quanto saiu por ela.
typedef MethodTotal = ({String name, Money cash, Money voucher});

/// Uma semana do mês e o dinheiro que saiu nela.
typedef WeekTotal = ({String label, Money cash});

/// O mês explicado (planilha nova, 06/12/2026): para onde foi o dinheiro,
/// quanto as contas fixas e as assinaturas levam da renda, onde mais se
/// gastou, como se pagou e como o gasto andou semana a semana.
///
/// Tudo sai do mesmo mês das telas (`MonthBudget`) e das linhas da
/// planilha (`ExportRow`), pelo que conta no mês: a compra parcelada entra
/// parcela a parcela, nas dívidas, como nas telas. Quem monta o arquivo só
/// arruma, não calcula.
@immutable
final class MonthInsights {
  const new _({
    required this.categories,
    required this.fixedBills,
    required this.subscriptions,
    required this.fixedPercent,
    required this.subscriptionsPercent,
    required this.places,
    required this.methods,
    required this.weeks,
  });

  /// O mês [budget], com as linhas [rows] da planilha.
  ///
  /// As contas fixas e as assinaturas saem das linhas [planLines] do plano,
  /// com o nome que a pessoa deu ("Streaming", "Música"): a categoria junta
  /// as duas em "Assinaturas" e esconde qual pesa mais.
  factory of({
    required MonthBudget budget,
    required List<ExportRow> rows,
    List<BudgetLine> planLines = const [],
  }) {
    return MonthInsights._(
      categories: _ranking(rows),
      fixedBills: _shares(budget, planLines, Block.fixed),
      subscriptions: _shares(budget, planLines, Block.subscription),
      fixedPercent: _ofIncome(budget, Block.fixed),
      subscriptionsPercent: _ofIncome(budget, Block.subscription),
      places: _places(rows),
      methods: _methods(rows),
      weeks: _weeks(rows, budget),
    );
  }

  /// Quantos lugares o ranking mostra.
  static const maxPlaces = 8;

  /// As categorias com gasto, da que mais levou para a que menos levou.
  final List<CategoryShare> categories;

  /// As contas fixas do plano, da maior para a menor.
  final List<IncomeShare> fixedBills;

  /// As assinaturas do mês, da maior para a menor.
  final List<IncomeShare> subscriptions;

  /// Quanto as contas fixas levam da renda em dinheiro; nulo sem renda.
  final int? fixedPercent;

  /// Quanto as assinaturas levam da renda em dinheiro; nulo sem renda.
  final int? subscriptionsPercent;

  /// Os lugares onde mais se gastou.
  final List<PlaceTotal> places;

  /// O que saiu por cada forma de pagamento.
  final List<MethodTotal> methods;

  /// O dinheiro que saiu em cada semana do mês.
  final List<WeekTotal> weeks;

  /// Pelos lançamentos do mês, os mesmos da aba "Lançamentos": somando a
  /// coluna do dinheiro de uma categoria lá, dá o que está aqui.
  static List<CategoryShare> _ranking(List<ExportRow> rows) {
    final byName = <String, CategoryShare>{};
    for (final row in rows) {
      final before = byName[row.category];
      byName[row.category] = (
        name: row.category,
        group: row.group,
        cash: (before?.cash ?? Money.zero) + row.countedCash,
        voucher: (before?.voucher ?? Money.zero) + row.countedVoucher,
        share: null,
      );
    }
    final total = rows.fold(Money.zero, (sum, row) => sum + row.countedCash);
    final list = [
      for (final c in byName.values)
        if (c.cash.isPositive || c.voucher.isPositive)
          (
            name: c.name,
            group: c.group,
            cash: c.cash,
            voucher: c.voucher,
            share: c.cash.isPositive ? Percent.of(c.cash, total) : null,
          ),
    ];
    return list..sort((a, b) => _bigger(a.cash, a.voucher, b.cash, b.voucher));
  }

  /// Quanto o previsto de [block] leva da renda.
  static int? _ofIncome(MonthBudget budget, Block block) =>
      Percent.of(budget.plannedOf(block), budget.cashIncome);

  static List<IncomeShare> _shares(
    MonthBudget budget,
    List<BudgetLine> lines,
    Block block,
  ) {
    final list = [
      for (final line in lines)
        if (line.block == block && line.amount.isPositive)
          (
            name: line.name,
            amount: line.amount,
            ofIncome: Percent.of(line.amount, budget.cashIncome),
          ),
    ];
    return list..sort((a, b) => b.amount.compareTo(a.amount));
  }

  static List<PlaceTotal> _places(List<ExportRow> rows) {
    final byName = <String, PlaceTotal>{};
    for (final row in rows.where((row) => !row.isReversal && _counts(row))) {
      final key = row.description.trim();
      final before = byName[key];
      byName[key] = (
        name: key,
        times: (before?.times ?? 0) + 1,
        cash: (before?.cash ?? Money.zero) + row.countedCash,
        voucher: (before?.voucher ?? Money.zero) + row.countedVoucher,
      );
    }
    final list = byName.values.toList()
      ..sort((a, b) => _bigger(a.cash, a.voucher, b.cash, b.voucher));
    return list.take(maxPlaces).toList();
  }

  static List<MethodTotal> _methods(List<ExportRow> rows) {
    final byName = <String, MethodTotal>{};
    for (final row in rows.where(_counts)) {
      final before = byName[row.method];
      byName[row.method] = (
        name: row.method,
        cash: (before?.cash ?? Money.zero) + row.countedCash,
        voucher: (before?.voucher ?? Money.zero) + row.countedVoucher,
      );
    }
    return byName.values.toList()
      ..sort((a, b) => _bigger(a.cash, a.voucher, b.cash, b.voucher));
  }

  /// Semanas de sete dias a partir do dia 1: "01 a 07", "08 a 14"... A
  /// última fica com o que sobra do mês.
  static List<WeekTotal> _weeks(List<ExportRow> rows, MonthBudget budget) {
    final last = budget.month.length;
    return [
      for (var start = 1; start <= last; start += 7)
        (
          label:
              '${_two(start)} a ${_two(start + 6 > last ? last : start + 6)}',
          cash: rows
              .where((row) => row.on.day >= start && row.on.day < start + 7)
              .fold(Money.zero, (sum, row) => sum + row.countedCash),
        ),
    ];
  }

  /// Se a linha tem algum valor que conta no mês: a compra parcelada não
  /// tem, e não aparece como lugar nem como forma de pagamento.
  static bool _counts(ExportRow row) =>
      !row.countedCash.isZero || !row.countedVoucher.isZero;

  static String _two(int day) => '$day'.padLeft(2, '0');

  /// O maior dinheiro primeiro; no empate, o maior vale. Dinheiro e vale
  /// não se somam nem para ordenar (RN-111).
  static int _bigger(Money aCash, Money aVoucher, Money bCash, Money bVoucher) {
    final cash = bCash.compareTo(aCash);
    return cash != 0 ? cash : bVoucher.compareTo(aVoucher);
  }
}
