import 'package:domain/src/balance/month_flow.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/budget/budget_line.dart';
import 'package:domain/src/budget/export_row.dart';
import 'package:domain/src/budget/export_statement.dart';
import 'package:domain/src/budget/month_budget.dart';
import 'package:domain/src/budget/month_insights.dart';
import 'package:domain/src/budget/month_record.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/ledger/category.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/ledger/payment_line.dart';
import 'package:domain/src/ledger/reversal.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender.dart';
import 'package:meta/meta.dart';

/// Um número do resumo do mês exportado, com o nome que a planilha usa.
typedef ExportLine = ({String label, Money amount});

/// O mês pronto para virar planilha (RN-1090): o resumo, com os números das
/// telas (RN-1136, RN-1138), e os lançamentos e estornos, um por linha.
///
/// O dono veio de uma planilha. Exportar é a garantia de que os dados dele
/// nunca ficam presos no app — e a conta é a mesma das telas, feita aqui,
/// porque quem monta o arquivo não calcula nada.
@immutable
final class MonthExport {
  const new _({
    required this.month,
    required this.budget,
    required this.summary,
    required this.rows,
    required this.insights,
    required this.record,
    required this.toPay,
    required this.flow,
    required this.open,
    required this.statements,
  });

  /// O mês [month] de [budget], com os lançamentos de [entries] que caem
  /// nele e os estornos de [reversals] que voltaram nele. [methodName] dá o
  /// nome de cada forma de pagamento pelo identificador. [record] é o que
  /// entrou e saiu de verdade, e [toPay], o que ainda falta pagar do mês.
  /// [planLines] são as linhas do plano do mês, para a aba do resumo;
  /// [flow], a conta linha por linha; [open], as contas em aberto; e
  /// [statements], a próxima fatura de cada cartão.
  factory of({
    required BudgetMonth month,
    required MonthBudget budget,
    required Iterable<Entry> entries,
    required Iterable<Reversal> reversals,
    required Map<String, Category> categories,
    required String Function(String methodId) methodName,
    required MonthRecord record,
    required Money toPay,
    List<BudgetLine> planLines = const [],
    MonthFlow flow = const MonthFlow.empty(),
    List<Obligation> open = const [],
    List<ExportStatement> statements = const [],
  }) {
    final rows = _Rows(categories, methodName, budget);
    final lines = _lines(month, rows, entries, reversals);
    return MonthExport._(
      month: month,
      budget: budget,
      record: record,
      toPay: toPay,
      flow: flow,
      open: open,
      statements: statements,
      summary: _summary(budget, record, toPay),
      rows: lines,
      insights: _insights(budget, lines, planLines),
    );
  }

  static MonthInsights _insights(
    MonthBudget budget,
    List<ExportRow> rows,
    List<BudgetLine> planLines,
  ) => MonthInsights.of(budget: budget, rows: rows, planLines: planLines);

  /// O mês.
  final BudgetMonth month;

  /// O previsto e o gasto por categoria, os mesmos das telas.
  final MonthBudget budget;

  /// O mês explicado: ranking, contas fixas e assinaturas, lugares.
  final MonthInsights insights;

  /// O resumo: o que entrou, o que saiu, o que falta pagar e o gasto por
  /// grupo.
  final List<ExportLine> summary;

  /// Os lançamentos e estornos do mês, por dia.
  final List<ExportRow> rows;

  /// O que entrou e saiu da conta no mês.
  final MonthRecord record;

  /// O que o mês ainda tem a pagar.
  final Money toPay;

  /// A conta do mês, linha por linha.
  final MonthFlow flow;

  /// As contas que ainda faltam pagar.
  final List<Obligation> open;

  /// A próxima fatura de cada cartão que já tem compra.
  final List<ExportStatement> statements;

  /// O total da coluna do dinheiro.
  Money get cashTotal => rows.fold(Money.zero, (sum, row) => sum + row.cash);

  /// O total da coluna do vale — à parte, nunca somado ao dinheiro (RN-111).
  Money get voucherTotal =>
      rows.fold(Money.zero, (sum, row) => sum + row.voucher);

  /// Os lançamentos que caem em [month] e os estornos que voltaram nele,
  /// por dia.
  static List<ExportRow> _lines(
    BudgetMonth month,
    _Rows rows,
    Iterable<Entry> entries,
    Iterable<Reversal> reversals,
  ) {
    final byId = {for (final entry in entries) entry.id: entry};
    return [
      for (final entry in entries)
        if (entry.occurredOn.budgetMonth == month) rows.entry(entry),
      for (final reversal in reversals)
        if (reversal.occurredOn.budgetMonth == month &&
            byId[reversal.entryId] != null)
          rows.reversal(reversal, byId[reversal.entryId]!),
    ]..sort(_byDay);
  }

  static int _byDay(ExportRow a, ExportRow b) {
    final day = a.on.compareTo(b.on);
    if (day != 0) return day;
    if (a.isReversal != b.isReversal) return a.isReversal ? 1 : -1;
    return a.description.compareTo(b.description);
  }

  static List<ExportLine> _summary(
    MonthBudget budget,
    MonthRecord record,
    Money toPay,
  ) => [
    (label: 'Entrou na conta', amount: record.cameIn),
    (label: 'Saiu da conta', amount: record.wentOut),
    if (record.leftOver.isNegative)
      (label: 'Saldo do mês, negativo', amount: -record.leftOver)
    else
      (label: 'Saldo do mês', amount: record.leftOver),
    (label: 'Ainda falta pagar', amount: toPay),
    if (budget.voucher.isPositive)
      (label: 'Vale alimentação do mês', amount: budget.voucher),
    (label: 'Gasto em contas fixas', amount: budget.spentOf(Block.fixed)),
    (label: 'Gasto em assinaturas', amount: budget.spentOf(Block.subscription)),
    (label: 'Gasto no dia a dia', amount: budget.spentOf(Block.variable)),
    (label: 'Pago em dívidas', amount: budget.spentOf(Block.debt)),
  ];
}

/// Monta as linhas, com os nomes que a planilha mostra.
///
/// O grupo de cada linha é o do Meu mês, e não o bloco cru da categoria: o
/// plano pode pôr a categoria em outro grupo, e o Resumo do mesmo arquivo
/// precisa bater com as linhas (RN-1007).
final class _Rows {
  new(this._categories, this._methodName, MonthBudget budget)
    : _blockOf = {for (final item in budget.items) item.categoryId: item.block};

  final Map<String, Category> _categories;
  final String Function(String methodId) _methodName;
  final Map<String, Block> _blockOf;

  static const Map<Block, String> _groups = {
    Block.fixed: 'Contas fixas',
    Block.subscription: 'Assinaturas',
    Block.variable: 'Dia a dia',
    Block.debt: 'Parcelas de dívida',
  };

  ExportRow entry(Entry entry) {
    final category = _categories[entry.categoryId];
    final counted = entry.spentIn(entry.occurredOn.budgetMonth);
    return ExportRow(
      on: entry.occurredOn,
      description: entry.description,
      category: category?.name ?? entry.categoryId,
      group: _groupOf(entry.categoryId),
      method: {
        for (final line in entry.paymentLines)
          _methodName(line.paymentMethodId),
      }.join(' + '),
      cash: _sum(entry.paymentLines, Tender.cash),
      voucher: _sum(entry.paymentLines, Tender.mealVoucher),
      installments: entry.installmentPlan?.count,
      countedCash: counted.cash,
      countedVoucher: counted.mealVoucher,
    );
  }

  /// O estorno vai na forma de pagamento por onde voltou, com o valor
  /// negativo: somar a coluna dá o que de fato saiu no mês.
  ExportRow reversal(Reversal reversal, Entry original) {
    final line = reversal.line;
    final back = -line.amount;
    final category = _categories[original.categoryId];
    return ExportRow(
      on: reversal.occurredOn,
      description: 'Estorno: ${original.description}',
      category: category?.name ?? original.categoryId,
      group: _groupOf(original.categoryId),
      method: _methodName(line.paymentMethodId),
      cash: line.tender == Tender.cash ? back : Money.zero,
      voucher: line.tender == Tender.mealVoucher ? back : Money.zero,
      isReversal: true,
    );
  }

  /// O grupo do Meu mês para a categoria [categoryId].
  String _groupOf(String categoryId) =>
      _groups[_blockOf[categoryId] ?? _categories[categoryId]?.block] ?? '';

  static Money _sum(List<PaymentLine> lines, Tender tender) => lines
      .where((line) => line.tender == tender)
      .fold(Money.zero, (sum, line) => sum + line.amount);
}
