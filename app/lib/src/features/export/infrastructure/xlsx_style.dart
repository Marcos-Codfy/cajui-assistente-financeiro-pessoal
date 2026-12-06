/// Os estilos de célula da planilha, na ordem de `cellXfs` em
/// `XlsxParts.styles`: o índice do enum é o número do estilo no arquivo.
///
/// A ordem não muda sem mudar o XML junto — um teste confere que os dois
/// têm o mesmo tamanho.
enum XlsxStyle {
  /// Texto comum.
  text,

  /// Texto em negrito.
  bold,

  /// Dinheiro: "R$ 1.234,56".
  money,

  /// Dinheiro em negrito.
  boldMoney,

  /// Data: "03/10/2026".
  date,

  /// Número inteiro.
  count,

  /// Percentual: "72%".
  percent,

  /// O título da aba: grande, na cor da marca.
  title,

  /// A linha de apoio abaixo do título: pequena e cinza.
  subtitle,

  /// O título de uma seção: letra branca sobre a cor da marca.
  section,

  /// O cabeçalho de uma tabela: negrito sobre areia, com linha embaixo.
  header,

  /// O rótulo de um número de destaque.
  kpiLabel,

  /// Um número de destaque, em dinheiro.
  kpiMoney,

  /// Um número de destaque, em percentual.
  kpiPercent,

  /// Texto na linha listrada de uma tabela.
  zebraText,

  /// Dinheiro na linha listrada.
  zebraMoney,

  /// Data na linha listrada.
  zebraDate,

  /// A sobra do mês: negrito, em verde.
  good,

  /// A falta do mês: negrito, em barro.
  bad,

  /// O rótulo de um total: negrito, com linha em cima.
  totalText,

  /// O valor de um total: negrito, com linha em cima.
  totalMoney,

  /// O percentual de um total: negrito, com linha em cima.
  totalPercent,

  /// Uma frase de explicação: itálico e cinza.
  note,
}
