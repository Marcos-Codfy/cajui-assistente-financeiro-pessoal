import 'package:cajui/src/features/export/infrastructure/account_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/cards_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/spending_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/summary_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_writer.dart';
import 'package:domain/domain.dart';

/// O desenho da planilha do mês (RN-1090): a conta, para onde foi, a próxima
/// fatura de cada cartão, o resumo e os lançamentos, um por linha, com o
/// título parado no alto, filtro em cada coluna, linhas listradas e os totais
/// no fim.
///
/// Só arruma o que o domínio já contou: nenhum número nasce aqui.
abstract final class MonthWorkbook {
  /// O nome do arquivo de [month]: "cajui-outubro-2026.xlsx".
  static String fileName(BudgetMonth month) =>
      'cajui-${CalendarWords.month(month)}-${month.year}.xlsx';

  /// As abas de [month]. A dos cartões só existe com compra na fatura.
  static List<XlsxSheet> of(MonthExport month) => [
    AccountSheet.of(month),
    SpendingSheet.of(month),
    if (month.statements.isNotEmpty) CardsSheet.of(month),
    SummarySheet.of(month),
    _entries(month),
  ];

  static const List<String> _titles = [
    'Data',
    'Descrição',
    'Categoria',
    'Grupo',
    'Forma de pagamento',
    'Dinheiro',
    'Vale',
    'Parcelas',
  ];

  static XlsxSheet _entries(MonthExport month) {
    final last = month.rows.length + 1;
    final lastColumn = XlsxWriter.column(_titles.length - 1);
    return XlsxSheet(
      name: 'Lançamentos',
      widths: const [12, 34, 22, 16, 26, 16, 14, 10],
      frozenRows: 1,
      autoFilter: 'A1:$lastColumn$last',
      heights: const {1: 20},
      rows: [
        [for (final title in _titles) XlsxText(title, style: XlsxStyle.header)],
        for (final (i, row) in month.rows.indexed) _row(row, striped: i.isOdd),
        [
          const XlsxText('Total', style: XlsxStyle.totalText),
          for (var i = 0; i < 4; i++)
            const XlsxEmpty(style: XlsxStyle.totalText),
          XlsxMoney(month.cashTotal, style: XlsxStyle.totalMoney),
          XlsxMoney(month.voucherTotal, style: XlsxStyle.totalMoney),
          const XlsxEmpty(style: XlsxStyle.totalText),
        ],
      ],
    );
  }

  /// Uma linha listrada a cada duas: o olho não pula de linha num mês de
  /// cem lançamentos.
  static List<XlsxCell> _row(ExportRow row, {required bool striped}) {
    final text = striped ? XlsxStyle.zebraText : XlsxStyle.text;
    final money = striped ? XlsxStyle.zebraMoney : XlsxStyle.money;
    return [
      XlsxDate(row.on, style: striped ? XlsxStyle.zebraDate : XlsxStyle.date),
      XlsxText(row.description, style: text),
      XlsxText(row.category, style: text),
      XlsxText(row.group, style: text),
      XlsxText(row.method, style: text),
      XlsxMoney(row.cash, style: money),
      XlsxMoney(row.voucher, style: money),
      if (row.installments case final count?)
        XlsxCount(count)
      else
        XlsxEmpty(style: striped ? XlsxStyle.zebraText : null),
    ];
  }
}
