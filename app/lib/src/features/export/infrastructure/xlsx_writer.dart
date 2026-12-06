import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_parts.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:domain/domain.dart';

/// Escreve as abas num arquivo `.xlsx`, que o Excel, o Google Planilhas e o
/// LibreOffice abrem (RN-1090).
abstract final class XlsxWriter {
  /// O tipo do arquivo, para quem o recebe saber com que app abrir.
  static const mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Os bytes do arquivo com as [sheets] abas.
  static Uint8List write(List<XlsxSheet> sheets) {
    final names = [for (final sheet in sheets) sheet.name];
    final archive = Archive()
      ..add(_part('[Content_Types].xml', XlsxParts.contentTypes(names.length)))
      ..add(_part('_rels/.rels', XlsxParts.rootRels))
      ..add(_part('xl/workbook.xml', XlsxParts.workbook(names)))
      ..add(
        _part(
          'xl/_rels/workbook.xml.rels',
          XlsxParts.workbookRels(names.length),
        ),
      )
      ..add(_part('xl/styles.xml', XlsxParts.styles));
    for (final (i, sheet) in sheets.indexed) {
      archive.add(_part('xl/worksheets/sheet${i + 1}.xml', worksheet(sheet)));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static ArchiveFile _part(String path, String xml) =>
      ArchiveFile.string(path, xml);

  /// O XML da aba [sheet], na ordem que o formato exige: vista, colunas,
  /// dados, filtro, mesclagem e formatação condicional.
  static String worksheet(XlsxSheet sheet) {
    final out = StringBuffer()
      ..writeln(XlsxParts.declaration)
      ..write('<worksheet xmlns="${XlsxParts.mainNs}">')
      ..write(_view(sheet))
      ..write(_columns(sheet.widths))
      ..write('<sheetData>');
    for (final (i, row) in sheet.rows.indexed) {
      out.write(_row(i + 1, row, sheet.heights[i + 1]));
    }
    out.write('</sheetData>');
    if (sheet.autoFilter case final range?) {
      out.write('<autoFilter ref="$range"/>');
    }
    out
      ..write(_merges(sheet.merges))
      ..write(_bars(sheet.dataBars))
      ..write('</worksheet>');
    return out.toString();
  }

  static String _columns(List<double> widths) {
    final cols = [
      for (final (i, width) in widths.indexed)
        '<col min="${i + 1}" max="${i + 1}" width="$width" customWidth="1"/>',
    ];
    return '<cols>${cols.join()}</cols>';
  }

  static String _row(int number, List<XlsxCell> cells, double? height) {
    final tall = height == null ? '' : ' ht="$height" customHeight="1"';
    final out = StringBuffer('<row r="$number"$tall>');
    for (final (j, cell) in cells.indexed) {
      out.write(_cell('${column(j)}$number', cell));
    }
    return (out..write('</row>')).toString();
  }

  /// As primeiras linhas paradas ao rolar e as linhas de grade.
  static String _view(XlsxSheet sheet) {
    final rows = sheet.frozenRows;
    final grid = sheet.gridLines ? '' : ' showGridLines="0"';
    final pane = rows == 0
        ? ''
        : '<pane ySplit="$rows" topLeftCell="A${rows + 1}" '
              'activePane="bottomLeft" state="frozen"/>';
    return '<sheetViews><sheetView$grid workbookViewId="0">$pane'
        '</sheetView></sheetViews>';
  }

  static String _merges(List<String> ranges) => ranges.isEmpty
      ? ''
      : '<mergeCells count="${ranges.length}">'
            '${ranges.map((r) => '<mergeCell ref="$r"/>').join()}</mergeCells>';

  /// Barras de proporção na cor da marca, de zero ao maior da faixa.
  static String _bars(List<String> ranges) =>
      [for (final (i, range) in ranges.indexed) _bar(range, i + 1)].join();

  static String _bar(String range, int priority) => [
    '<conditionalFormatting sqref="$range">',
    '<cfRule type="dataBar" priority="$priority">',
    '<dataBar><cfvo type="num" val="0"/><cfvo type="max"/>',
    '<color rgb="FFE0A089"/></dataBar>',
    '</cfRule></conditionalFormatting>',
  ].join();

  static String _cell(String ref, XlsxCell cell) {
    final style = (cell.style ?? _defaultStyle(cell)).index;
    return switch (cell) {
      XlsxText(:final text) => _text(ref, text, style),
      XlsxMoney(:final amount) => _number(ref, decimal(amount), style),
      XlsxDate(:final date) => _number(ref, '${serial(date)}', style),
      XlsxCount(:final value) => _number(ref, '$value', style),
      XlsxPercent(:final percent) => _number(ref, '${percent / 100}', style),
      XlsxEmpty() => cell.style == null ? '' : '<c r="$ref" s="$style"/>',
    };
  }

  static XlsxStyle _defaultStyle(XlsxCell cell) => switch (cell) {
    XlsxText(:final bold) => bold ? XlsxStyle.bold : XlsxStyle.text,
    XlsxMoney(:final bold) => bold ? XlsxStyle.boldMoney : XlsxStyle.money,
    XlsxDate() => XlsxStyle.date,
    XlsxCount() => XlsxStyle.count,
    XlsxPercent() => XlsxStyle.percent,
    XlsxEmpty() => XlsxStyle.text,
  };

  static String _text(String ref, String text, int style) {
    final styled = style == 0 ? '' : ' s="$style"';
    final inline =
        '<is><t xml:space="preserve">${XlsxParts.escape(text)}</t></is>';
    return '<c r="$ref" t="inlineStr"$styled>$inline</c>';
  }

  static String _number(String ref, String value, int style) =>
      '<c r="$ref" s="$style"><v>$value</v></c>';

  /// A letra da coluna [index], a partir de zero: 0 → A, 26 → AA.
  static String column(int index) {
    final letter = String.fromCharCode(65 + index % 26);
    return index < 26 ? letter : '${column(index ~/ 26 - 1)}$letter';
  }

  /// [amount] em reais, com ponto decimal e sem arredondar: o valor exato,
  /// que o formato da célula mostra como real.
  static String decimal(Money amount) {
    final cents = amount.cents.abs();
    final sign = amount.isNegative ? '-' : '';
    return '$sign${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
  }

  /// [date] no número de série das planilhas: os dias desde 30/12/1899.
  static int serial(LocalDate date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1899, 12, 30)).inDays;
}
