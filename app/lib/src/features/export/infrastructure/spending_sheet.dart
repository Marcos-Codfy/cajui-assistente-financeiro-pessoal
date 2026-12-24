import 'package:cajui/src/core/appearance/flow_look.dart';
import 'package:cajui/src/features/export/infrastructure/sheet_builder.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:domain/domain.dart';

/// A aba "Para onde foi": cada grupo, a parte dele no que entrou e o que há
/// dentro. É a mesma divisão do gráfico do app.
abstract final class SpendingSheet {
  /// A aba de [month].
  static XlsxSheet of(MonthExport month) {
    final flow = month.flow;
    final sheet = SheetBuilder(4)
      ..title('Para onde foi')
      ..note('Só o que já foi pago neste mês.')
      ..section('Por grupo')
      ..header(['Grupo', 'Valor', '% do que entrou', '% do que saiu']);
    final first = sheet.next;
    for (final group in FlowGroup.values) {
      final spent = flow.spentOn(group);
      if (spent.isPositive) {
        sheet.add(_share(FlowLook.nameOf(group), spent, flow));
      }
    }
    sheet.bars(2, first, sheet.next - 1);
    if (month.record.leftOver.isPositive) {
      sheet.add(_balance(month.record.leftOver, flow));
    }
    for (final group in FlowGroup.values) {
      _inside(sheet, flow, group);
    }
    return sheet.build(name: 'Para onde foi', widths: const [38, 18, 18, 18]);
  }

  static List<XlsxCell> _balance(Money left, MonthFlow flow) => [
    const XlsxText('Saldo do mês', style: XlsxStyle.totalText),
    XlsxMoney(left, style: XlsxStyle.totalMoney),
    _percent(left.percentOf(flow.totalIn), style: XlsxStyle.totalPercent),
    const XlsxEmpty(style: XlsxStyle.totalText),
  ];

  static List<XlsxCell> _share(String name, Money amount, MonthFlow flow) => [
    XlsxText(name),
    XlsxMoney(amount),
    _percent(amount.percentOf(flow.totalIn)),
    _percent(amount.percentOf(flow.totalOut)),
  ];

  static void _inside(SheetBuilder sheet, MonthFlow flow, FlowGroup group) {
    final parts = flow.partsOf(group);
    if (parts.isEmpty) return;
    sheet.section(FlowLook.nameOf(group));
    for (final part in parts) {
      sheet.add([XlsxText(part.name), XlsxMoney(part.amount)]);
    }
  }

  static XlsxCell _percent(int? percent, {XlsxStyle? style}) =>
      switch (percent) {
        null => XlsxEmpty(style: style),
        0 => XlsxText('menos de 1%', style: style),
        _ => XlsxPercent(percent, style: style),
      };
}
