import 'dart:convert';
import 'dart:typed_data';

import 'package:cajui/src/features/export/infrastructure/pdf_font.dart';

/// Uma cor do PDF, cada parte de 0 a 1.
typedef PdfInk = ({double red, double green, double blue});

/// Um PDF escrito à mão, com texto e retângulos: é tudo o que o relatório
/// precisa, e evita um pacote inteiro dentro do app.
///
/// O papel é A4 e a altura se conta de cima para baixo, como numa tela.
final class PdfWriter {
  /// O tipo do arquivo.
  static const mimeType = 'application/pdf';

  /// A largura do papel, em pontos.
  static const double width = 595;

  /// A altura do papel, em pontos.
  static const double height = 842;

  final _pages = <StringBuffer>[];

  /// Quantas páginas já há.
  int get pageCount => _pages.length;

  /// Começa uma página.
  void addPage() => _pages.add(StringBuffer());

  /// Um retângulo cheio na página de agora.
  void rect(double x, double y, double w, double h, PdfInk ink) =>
      _pages.last.writeln(
        '${_ink(ink)} rg ${_n(x)} ${_n(height - y - h)} ${_n(w)} ${_n(h)} '
        're f',
      );

  /// [text] com a base das letras em [y]. Com [alignRight], [x] é onde ele
  /// termina.
  void text(
    String text,
    double x,
    double y,
    double size,
    PdfInk ink, {
    bool bold = false,
    bool alignRight = false,
    int? page,
  }) {
    final shown = _printable(text);
    final left = alignRight ? x - PdfFont.widthOf(shown, size, bold: bold) : x;
    (page == null ? _pages.last : _pages[page]).writeln(
      'BT ${_ink(ink)} rg /${bold ? 'B' : 'R'} ${_n(size)} Tf '
      '${_n(left)} ${_n(height - y)} Td <${_hex(shown)}> Tj ET',
    );
  }

  /// O arquivo pronto.
  Uint8List build() => _file([
    '<< /Type /Catalog /Pages 2 0 R /Lang (pt-BR) >>',
    _index(),
    _font('Helvetica'),
    _font('Helvetica-Bold'),
    for (final (index, page) in _pages.indexed) ...[
      _page(index),
      '<< /Length ${page.length} >>\nstream\n${page}endstream',
    ],
  ]);

  String _index() {
    final kids = [for (var i = 0; i < _pages.length; i++) '${_pageId(i)} 0 R'];
    return '<< /Type /Pages /Count ${kids.length} '
        '/Kids [${kids.join(' ')}] >>';
  }

  static String _page(int index) =>
      '<< /Type /Page /Parent 2 0 R '
      '/MediaBox [0 0 ${_n(width)} ${_n(height)}] '
      '/Resources << /Font << /R 3 0 R /B 4 0 R >> >> '
      '/Contents ${_pageId(index) + 1} 0 R >>';

  static const _firstPage = 5;

  static int _pageId(int index) => _firstPage + index * 2;

  static String _font(String name) =>
      '<< /Type /Font /Subtype /Type1 /BaseFont /$name '
      '/Encoding /WinAnsiEncoding >>';

  /// Os objetos e, no fim, o índice de onde cada um começa.
  static Uint8List _file(List<String> objects) {
    final out = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[];
    for (final (index, object) in objects.indexed) {
      offsets.add(out.length);
      out.write('${index + 1} 0 obj\n$object\nendobj\n');
    }
    final start = out.length;
    out
      ..write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n')
      ..writeAll([
        for (final offset in offsets)
          '${'$offset'.padLeft(10, '0')} 00000 n \n',
      ])
      ..write(
        'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
        'startxref\n$start\n%%EOF\n',
      );
    // Tudo aqui é ASCII, porque o texto vai em hexadecimal: uma letra é um
    // byte, e as posições batem.
    return ascii.encode(out.toString());
  }

  static String _n(double value) => value.toStringAsFixed(2);

  static String _ink(PdfInk ink) =>
      '${_n(ink.red)} ${_n(ink.green)} ${_n(ink.blue)}';

  static String _hex(String text) => [
    for (final unit in text.codeUnits) unit.toRadixString(16).padLeft(2, '0'),
  ].join();

  static const _replaced = {
    '\u00a0': ' ',
    '\u202f': ' ',
    '\u2018': "'",
    '\u2019': "'",
    '\u201c': '"',
    '\u201d': '"',
    '\u2013': '-',
    '\u2014': '-',
    '\u2212': '-',
    '\u2022': '\u00b7',
    '\u2026': '...',
  };

  /// Só o que a letra do PDF sabe desenhar; emoji some, em vez de virar
  /// rabisco.
  static String _printable(String text) {
    var known = text;
    for (final MapEntry(:key, :value) in _replaced.entries) {
      known = known.replaceAll(key, value);
    }
    return known
        .replaceAll(RegExp(r'[^\u0020-\u007e\u00a1-\u00ff]'), '')
        .trimRight();
  }
}
