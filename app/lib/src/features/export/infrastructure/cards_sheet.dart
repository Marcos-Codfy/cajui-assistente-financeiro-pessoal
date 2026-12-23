import 'package:cajui/src/features/export/infrastructure/sheet_builder.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:domain/domain.dart';

/// A aba "Cartões": a próxima fatura de cada um, compra por compra.
abstract final class CardsSheet {
  /// A aba de [month].
  static XlsxSheet of(MonthExport month) {
    final sheet = SheetBuilder(3)
      ..title('Próxima fatura de cada cartão')
      ..note(
        'Compra no crédito só sai do saldo quando a fatura é paga. Aqui está '
        'o que já caiu na próxima.',
      );
    for (final statement in month.statements) {
      sheet
        ..section(statement.card)
        ..header(['Compra', 'Tipo', 'Valor']);
      for (final line in statement.lines) {
        sheet.add([
          XlsxText(line.name),
          XlsxText(_kind(line)),
          XlsxMoney(line.amount),
        ]);
      }
      sheet.add([
        const XlsxText('Total até agora', style: XlsxStyle.totalText),
        const XlsxEmpty(style: XlsxStyle.totalText),
        XlsxMoney(statement.total, style: XlsxStyle.totalMoney),
      ]);
    }
    return sheet.build(name: 'Cartões', widths: const [40, 18, 18]);
  }

  static String _kind(CardStatementLine line) => line.isInstallment
      ? 'parcela ${line.number} de ${line.total}'
      : 'dia ${line.on!.day}';
}
