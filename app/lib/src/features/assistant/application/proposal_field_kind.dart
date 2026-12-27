/// Como se preenche um campo da ficha (RN-1202).
enum ProposalFieldKind {
  /// Um nome, digitado.
  text('texto'),

  /// Um dia do mês, de 1 a 31.
  day('dia'),

  /// Um valor, em centavos.
  money('valor'),

  /// Uma quantidade, como o número de parcelas.
  count('numero'),

  /// Uma das opções que vieram com o campo.
  choice('escolha');

  new(this.wire);

  /// Como o tipo viaja.
  final String wire;

  /// O tipo escrito como [wire]; `null` para um que este app não conhece.
  static ProposalFieldKind? parse(Object? wire) =>
      values.where((kind) => kind.wire == wire).firstOrNull;
}
