import 'package:cajui/src/features/export/infrastructure/sheet_builder.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:domain/domain.dart';

/// A aba "Resumo" (planilha nova, 06/12/2026): o mês explicado em uma
/// página. Primeiro os números grandes; depois para onde foi o dinheiro,
/// quanto as contas fixas e as assinaturas levam da renda, onde mais se
/// gastou, como se pagou, a semana a semana e, no fim, a conta do mês.
///
/// Só arruma o que o domínio contou (`MonthExport`, `MonthInsights`).
abstract final class SummarySheet {
  /// A aba de [month].
  static XlsxSheet of(MonthExport month) {
    final sheet = SheetBuilder(4);
    final name = CalendarWords.monthCapitalized(month.month);
    sheet
      ..title('$name de ${month.month.year}')
      ..note('O mês no Cajui: os mesmos números do app.');
    _figures(sheet, month);
    _categories(sheet, month.insights);
    _bills(sheet, month);
    _places(sheet, month.insights);
    _methods(sheet, month.insights);
    _weeks(sheet, month.insights);
    _account(sheet, month);
    return sheet.build(name: 'Resumo', widths: const [38, 18, 14, 16]);
  }

  static void _figures(SheetBuilder sheet, MonthExport month) {
    final left = month.record.leftOver;
    sheet
      ..section('O mês em números')
      ..add(_kpi('Entrou na conta', month.record.cameIn))
      ..add(_kpi('Saiu da conta', month.record.wentOut))
      ..add(
        left.isNegative
            ? _kpi('Saiu a mais do que entrou', -left, style: XlsxStyle.bad)
            : _kpi('Entrou a mais do que saiu', left, style: XlsxStyle.good),
      )
      ..add(_kpi('Ainda falta pagar', month.toPay));
    if (month.budget.voucher.isPositive) {
      sheet.add(_kpi('Vale alimentação do mês', month.budget.voucher));
    }
  }

  static List<XlsxCell> _kpi(
    String label,
    Money amount, {
    XlsxStyle style = XlsxStyle.kpiMoney,
  }) => [
    XlsxText(label, style: XlsxStyle.kpiLabel),
    XlsxMoney(amount, style: style),
  ];

  static void _categories(SheetBuilder sheet, MonthInsights insights) {
    sheet.section('Para onde foi o dinheiro');
    if (insights.categories.isEmpty) {
      sheet.note('Nenhum gasto lançado neste mês.');
      return;
    }
    sheet.header(['Categoria', 'Dinheiro', '% do dinheiro', 'Vale']);
    final first = sheet.next;
    for (final category in insights.categories) {
      sheet.add([
        XlsxText(category.name),
        XlsxMoney(category.cash),
        _percent(category.share),
        XlsxMoney(category.voucher),
      ]);
    }
    sheet
      ..bars(2, first, sheet.next - 1)
      ..note(
        'Dinheiro e vale em colunas separadas: o vale nunca soma ao dinheiro.',
      );
  }

  static void _bills(SheetBuilder sheet, MonthExport month) {
    final insights = month.insights;
    sheet
      ..section('Contas fixas e assinaturas')
      ..header(['Conta', 'Previsto', '% da renda', '']);
    _group(sheet, 'Contas fixas', insights.fixedBills, (
      month.budget.plannedOf(Block.fixed),
      insights.fixedPercent,
    ));
    _group(sheet, 'Assinaturas', insights.subscriptions, (
      month.budget.plannedOf(Block.subscription),
      insights.subscriptionsPercent,
    ));
    if (insights.subscriptionsPercent case final percent?
        when month.budget.plannedOf(Block.subscription).isPositive) {
      sheet.note(
        'As assinaturas levam $percent% da renda em dinheiro; as contas '
        'fixas, ${insights.fixedPercent ?? 0}%.',
      );
    }
  }

  /// As linhas de um grupo e o total previsto dele.
  static void _group(
    SheetBuilder sheet,
    String label,
    List<IncomeShare> lines,
    (Money, int?) total,
  ) {
    for (final line in lines) {
      sheet.add([
        XlsxText(line.name),
        XlsxMoney(line.amount),
        _percent(line.ofIncome),
      ]);
    }
    sheet.add([
      XlsxText('$label, no total', style: XlsxStyle.totalText),
      XlsxMoney(total.$1, style: XlsxStyle.totalMoney),
      if (total.$1.isPositive)
        _percent(total.$2, style: XlsxStyle.totalPercent)
      else
        const XlsxEmpty(style: XlsxStyle.totalPercent),
    ]);
  }

  static void _places(SheetBuilder sheet, MonthInsights insights) {
    if (insights.places.isEmpty) return;
    sheet
      ..section('Onde mais gastou')
      ..header(['Lugar', 'Dinheiro', 'Vezes', 'Vale']);
    final first = sheet.next;
    for (final place in insights.places) {
      sheet.add([
        XlsxText(place.name),
        XlsxMoney(place.cash),
        XlsxCount(place.times),
        XlsxMoney(place.voucher),
      ]);
    }
    sheet.bars(1, first, sheet.next - 1);
  }

  static void _methods(SheetBuilder sheet, MonthInsights insights) {
    if (insights.methods.isEmpty) return;
    sheet
      ..section('Como pagou')
      ..header(['Forma de pagamento', 'Dinheiro', '', 'Vale']);
    for (final method in insights.methods) {
      sheet.add([
        XlsxText(method.name),
        XlsxMoney(method.cash),
        const XlsxEmpty(),
        XlsxMoney(method.voucher),
      ]);
    }
  }

  static void _weeks(SheetBuilder sheet, MonthInsights insights) {
    sheet
      ..section('Semana a semana')
      ..header(['Dias do mês', 'Dinheiro', '', '']);
    final first = sheet.next;
    for (final week in insights.weeks) {
      sheet.add([XlsxText('Dias ${week.label}'), XlsxMoney(week.cash)]);
    }
    sheet.bars(1, first, sheet.next - 1);
  }

  /// O resumo por escrito: o que entrou, saiu, falta pagar e o gasto por
  /// grupo.
  static void _account(SheetBuilder sheet, MonthExport month) {
    sheet.section('A conta do mês');
    for (final line in month.summary) {
      sheet.add([XlsxText(line.label), XlsxMoney(line.amount)]);
    }
    sheet.note('Só o que aconteceu: conta em aberto não entra no que saiu.');
  }

  /// O percentual; zero vira "menos de 1%", que é o que ele quer dizer:
  /// R$ 22 de R$ 5.600 não é nada, mas é alguma coisa.
  static XlsxCell _percent(int? percent, {XlsxStyle? style}) =>
      switch (percent) {
        null => XlsxEmpty(style: style),
        0 => XlsxText('menos de 1%', style: style),
        _ => XlsxPercent(percent, style: style),
      };
}
