/// Como a pessoa preenche um dado da ficha: é o que o app desenha.
enum ProposalFieldKind {
  /// Texto livre.
  text('texto'),

  /// Um dia do mês, num calendário de 1 a 31.
  day('dia'),

  /// Um valor em dinheiro, em centavos.
  money('valor'),

  /// Uma contagem, como a de parcelas.
  count('numero'),

  /// Uma de várias opções.
  choice('escolha');

  new(this.wire);

  /// Como o tipo viaja.
  final String wire;
}
