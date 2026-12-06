import 'package:cajui/src/features/export/infrastructure/xlsx_cell.dart';
import 'package:meta/meta.dart';

/// Uma aba da planilha: o nome, a largura de cada coluna, em caracteres, e as
/// linhas, de cima para baixo.
@immutable
final class XlsxSheet {
  /// Cria a aba [name]. Com [frozenRows], as primeiras linhas ficam paradas
  /// ao rolar — o título das colunas à vista no mês de cem lançamentos.
  const new({
    required this.name,
    required this.widths,
    required this.rows,
    this.frozenRows = 0,
    this.merges = const [],
    this.autoFilter,
    this.dataBars = const [],
    this.heights = const {},
    this.gridLines = true,
  });

  /// O nome que aparece na aba. O Excel aceita até 31 caracteres.
  final String name;

  /// A largura de cada coluna, na ordem.
  final List<double> widths;

  /// As linhas.
  final List<List<XlsxCell>> rows;

  /// Quantas linhas do alto ficam paradas.
  final int frozenRows;

  /// As faixas de células mescladas: "A1:D1".
  final List<String> merges;

  /// A faixa com o filtro do cabeçalho: "A1:H40".
  final String? autoFilter;

  /// As faixas com barra de proporção dentro da célula: "C6:C14". É o
  /// gráfico que toda planilha abre — Excel, Google Planilhas e LibreOffice.
  final List<String> dataBars;

  /// A altura de algumas linhas, em pontos, pelo número da linha (de 1).
  final Map<int, double> heights;

  /// Se mostra as linhas de grade. O resumo fica sem elas: parece relatório.
  final bool gridLines;
}
