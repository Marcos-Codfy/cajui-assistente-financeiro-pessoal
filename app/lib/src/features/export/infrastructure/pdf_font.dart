/// As medidas da Helvetica, que todo leitor de PDF já tem: sem elas não dá
/// para quebrar linha nem alinhar valor à direita.
abstract final class PdfFont {
  /// As larguras de ` ` a `~`, em milésimos do tamanho da letra.
  static const _widths = [
    278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, //
    278, 278, 556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, //
    584, 584, 584, 556, 1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, //
    500, 667, 556, 833, 722, 778, 667, 778, 722, 667, 611, 722, 667, 944, //
    667, 667, 611, 278, 278, 278, 469, 556, 333, 556, 556, 500, 556, 556, //
    278, 556, 556, 222, 222, 500, 222, 833, 556, 556, 556, 556, 333, 500, //
    278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584,
  ];

  static const _first = 0x20;
  static const _unknown = 556;

  /// O negrito é um pouco mais largo; a folga evita encostar na borda.
  static const _boldFactor = 1.07;

  static const _accented = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
  static const _plain = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';

  /// A largura de [text] no tamanho [size].
  static double widthOf(String text, double size, {bool bold = false}) {
    var units = 0;
    for (final letter in text.split('')) {
      final accent = _accented.indexOf(letter);
      final plain = accent < 0 ? letter : _plain[accent];
      final index = plain.codeUnitAt(0) - _first;
      units += index >= 0 && index < _widths.length ? _widths[index] : _unknown;
    }
    return units / 1000 * size * (bold ? _boldFactor : 1);
  }

  /// [text] em linhas que cabem em [width]. A palavra maior que a linha é
  /// partida: passar da borda seria perdê-la no papel.
  static List<String> wrap(String text, double size, double width) {
    final lines = <String>[];
    for (final paragraph in text.split('\n')) {
      var line = '';
      for (final word in paragraph.split(' ')) {
        final joined = line.isEmpty ? word : '$line $word';
        if (widthOf(joined, size) <= width) {
          line = joined;
          continue;
        }
        if (line.isNotEmpty) lines.add(line);
        final pieces = _cut(word, size, width);
        lines.addAll(pieces.take(pieces.length - 1));
        line = pieces.last;
      }
      lines.add(line);
    }
    return lines;
  }

  /// [word] em pedaços que cabem; inteira, na imensa maioria das vezes.
  static List<String> _cut(String word, double size, double width) {
    final pieces = [''];
    for (final letter in word.split('')) {
      final longer = '${pieces.last}$letter';
      if (widthOf(longer, size) <= width) {
        pieces.last = longer;
      } else {
        pieces.add(letter);
      }
    }
    return pieces;
  }
}
