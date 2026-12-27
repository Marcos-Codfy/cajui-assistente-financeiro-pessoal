import 'dart:typed_data';

import 'package:cajui/src/features/export/infrastructure/pdf_font.dart';
import 'package:cajui/src/features/export/infrastructure/pdf_writer.dart';

/// O papel do relatório: escreve de cima para baixo e vira a página sozinho,
/// sem deixar um título no pé dela.
final class PdfSheet {
  /// Abre o papel, já com a primeira página.
  new() {
    _turn();
  }

  final _out = PdfWriter();
  double _y = 0;

  static const double _margin = 48;
  static const double _right = PdfWriter.width - _margin;
  static const double _bottom = PdfWriter.height - 64;
  static const double _body = 10.5;
  static const double _line = 15;
  static const double _titleRoom = 90;

  static const PdfInk _cajui = (red: 0.725, green: 0.239, blue: 0.090);
  static const PdfInk _sand = (red: 0.953, green: 0.918, blue: 0.863);
  static const PdfInk _gold = (red: 0.851, green: 0.643, blue: 0.255);
  static const PdfInk _ink = (red: 0.165, green: 0.114, blue: 0.090);
  static const PdfInk _soft = (red: 0.373, green: 0.306, blue: 0.267);
  static const PdfInk _white = (red: 1, green: 1, blue: 1);

  /// A largura do que se escreve.
  static const double _wide = _right - _margin;

  void _turn() {
    _out.addPage();
    _y = _margin;
  }

  void _need(double room) {
    if (_y + room > _bottom) _turn();
  }

  /// A faixa do alto, com o nome do relatório e o resultado do mês.
  void cover(String title, String headline) {
    const band = 112.0;
    _out
      ..rect(0, 0, PdfWriter.width, band, _cajui)
      ..rect(0, band, PdfWriter.width, 4, _gold)
      ..text('Cajui', _margin, 34, 11, _white, bold: true)
      ..text(title, _margin, 64, 22, _white, bold: true)
      ..text(headline, _margin, 88, 12, _white);
    _y = band + 34;
  }

  /// Um título de seção.
  void heading(String text) {
    _need(_titleRoom);
    _y += 14;
    _out.text(text, _margin, _y, 14, _cajui, bold: true);
    _y += 20;
  }

  /// Um parágrafo, quebrado em linhas.
  void paragraph(String text, {bool isSoft = false}) {
    for (final line in PdfFont.wrap(text, _body, _wide)) {
      _need(_line);
      _out.text(line, _margin, _y, _body, isSoft ? _soft : _ink);
      _y += _line;
    }
    _y += 3;
  }

  /// Uma linha com o nome à esquerda e o valor à direita.
  void row(String label, String value) {
    _need(_line);
    _out
      ..text(_fit(label), _margin, _y, _body, _ink)
      ..text(value, _right, _y, _body, _ink, bold: true, alignRight: true);
    _y += _line + 3;
  }

  /// Uma barra com o valor dela, do tamanho de [share], de 0 a 1; [mark] é
  /// onde ela estava antes.
  void bar(
    String label,
    String value, {
    required double share,
    double? mark,
    String? note,
  }) {
    _need(_line * 3);
    row(label, value);
    _y -= 10;
    _out
      ..rect(_margin, _y, _wide, 7, _sand)
      ..rect(_margin, _y, _wide * share.clamp(0, 1), 7, _cajui);
    if (mark != null && mark > 0) {
      _out.rect(_margin + _wide * mark.clamp(0, 1) - 1, _y - 2, 2, 11, _ink);
    }
    _y += 19;
    if (note != null) {
      _out.text(note, _margin, _y, 9, _soft);
      _y += _line;
    }
    _y += 4;
  }

  /// O nome comprido termina em reticências antes do valor.
  static String _fit(String label) {
    const room = _wide - 110;
    var shown = label;
    while (PdfFont.widthOf(shown, _body) > room) {
      shown = shown.substring(0, shown.length - 1);
    }
    return shown == label ? label : '${shown.trimRight()}...';
  }

  /// Fecha o papel, com [footer] e o número em cada página.
  Uint8List close(String footer) {
    const y = PdfWriter.height - 32;
    final count = _out.pageCount;
    for (var page = 0; page < count; page++) {
      _out
        ..text(footer, _margin, y, 8.5, _soft, page: page)
        ..text(
          '${page + 1} de $count',
          _right,
          y,
          8.5,
          _soft,
          alignRight: true,
          page: page,
        );
    }
    return _out.build();
  }
}
