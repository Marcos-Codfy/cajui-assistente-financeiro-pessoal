import 'package:cajui/src/features/export/infrastructure/sheet_builder.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:domain/domain.dart';

/// A aba "Conta": o que entrou, o que saiu, o saldo e, só depois dele, o que
/// falta pagar. É a mesma ordem da tela "A conta".
abstract final class AccountSheet {
  /// A aba de [month].
  static XlsxSheet of(MonthExport month) {
    final sheet = SheetBuilder(3);
    final name = CalendarWords.monthCapitalized(month.month);
    sheet
      ..title('$name de ${month.month.year}')
      ..note('Só o que aconteceu. Conta em aberto aparece depois do saldo.');
    _side(sheet, 'Entrou', month.flow.cameIn, month.flow.totalIn);
    _side(sheet, 'Saiu', month.flow.wentOut, month.flow.totalOut);
    _balance(sheet, month.record.leftOver);
    _open(sheet, month);
    return sheet.build(name: 'Conta', widths: const [40, 16, 18]);
  }

  static void _side(
    SheetBuilder sheet,
    String title,
    List<FlowItem> items,
    Money total,
  ) {
    sheet
      ..section(title)
      ..header(['Conta', 'Dia', 'Valor']);
    for (final item in items) {
      sheet.add([
        XlsxText(item.name),
        XlsxDate(item.on),
        XlsxMoney(item.amount),
      ]);
    }
    sheet.add([
      XlsxText('Total que ${title.toLowerCase()}', style: XlsxStyle.totalText),
      const XlsxEmpty(style: XlsxStyle.totalText),
      XlsxMoney(total, style: XlsxStyle.totalMoney),
    ]);
  }

  static void _balance(SheetBuilder sheet, Money left) => sheet
    ..section('Saldo do mês')
    ..add([
      const XlsxText('Entrou menos saiu', style: XlsxStyle.kpiLabel),
      const XlsxEmpty(),
      XlsxMoney(left, style: left.isNegative ? XlsxStyle.bad : XlsxStyle.good),
    ]);

  static void _open(SheetBuilder sheet, MonthExport month) {
    sheet.section('Falta pagar');
    if (month.open.isEmpty) {
      sheet.note('Nenhuma conta em aberto.');
      return;
    }
    sheet.header(['Conta', 'Vence em', 'Valor']);
    for (final item in month.open) {
      sheet.add([
        XlsxText(item.name),
        if (item.dueOn case final due?)
          XlsxDate(due)
        else
          const XlsxText('sem dia'),
        XlsxMoney(item.open),
      ]);
    }
    sheet.add([
      const XlsxText('Total em aberto', style: XlsxStyle.totalText),
      const XlsxEmpty(style: XlsxStyle.totalText),
      XlsxMoney(month.toPay, style: XlsxStyle.totalMoney),
    ]);
  }
}
