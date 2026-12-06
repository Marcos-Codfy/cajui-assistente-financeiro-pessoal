import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_sheet.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_style.dart';
import 'package:cajui/src/features/export/infrastructure/xlsx_writer.dart';

/// Monta uma aba linha a linha, lembrando onde ficou cada coisa: a faixa
/// mesclada do título da seção e a coluna com a barra de proporção. Quem
/// desenha o resumo só diz o que vem em seguida.
final class SheetBuilder {
  /// Cria o construtor de uma aba com [columns] colunas de conteúdo.
  new(this.columns);

  /// Quantas colunas a aba usa: o título e as seções ocupam todas.
  final int columns;

  final _rows = <List<XlsxCell>>[];
  final _merges = <String>[];
  final _bars = <String>[];
  final _heights = <int, double>{};

  /// O número da próxima linha, contando de 1.
  int get next => _rows.length + 1;

  String get _last => XlsxWriter.column(columns - 1);

  /// O título da aba, grande e mesclado.
  void title(String text) {
    _merges.add('A$next:$_last$next');
    _heights[next] = 32;
    _rows.add([XlsxText(text, style: XlsxStyle.title)]);
  }

  /// Uma frase cinza, mesclada na largura da aba.
  void note(String text, {XlsxStyle style = XlsxStyle.note}) {
    _merges.add('A$next:$_last$next');
    _rows.add([XlsxText(text, style: style)]);
  }

  /// O começo de uma seção: uma faixa na cor da marca.
  void section(String text) {
    if (_rows.isNotEmpty) blank();
    _merges.add('A$next:$_last$next');
    _heights[next] = 22;
    _rows.add([
      XlsxText(text, style: XlsxStyle.section),
      for (var i = 1; i < columns; i++)
        const XlsxEmpty(style: XlsxStyle.section),
    ]);
  }

  /// O cabeçalho de uma tabela.
  void header(List<String> titles) => _rows.add([
    for (final title in titles) XlsxText(title, style: XlsxStyle.header),
  ]);

  /// Uma linha qualquer.
  void add(List<XlsxCell> cells) => _rows.add(cells);

  /// Uma linha vazia.
  void blank() => _rows.add(const [XlsxEmpty()]);

  /// Põe a barra de proporção na coluna [column] (de 0), das linhas [from]
  /// a [to], quando houver alguma.
  void bars(int column, int from, int to) {
    if (to < from) return;
    final letter = XlsxWriter.column(column);
    _bars.add('$letter$from:$letter$to');
  }

  /// A aba pronta.
  XlsxSheet build({required String name, required List<double> widths}) =>
      XlsxSheet(
        name: name,
        widths: widths,
        rows: List.unmodifiable(_rows),
        merges: List.unmodifiable(_merges),
        dataBars: List.unmodifiable(_bars),
        heights: Map.unmodifiable(_heights),
        gridLines: false,
      );
}
