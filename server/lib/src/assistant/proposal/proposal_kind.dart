/// O que uma proposta faz com o cadastro quando a pessoa diz sim.
enum ProposalKind {
  /// Cadastra algo novo.
  save('guardar'),

  /// Muda algo que já existe.
  correct('corrigir'),

  /// Tira algo do cadastro.
  remove('apagar');

  new(this.wire);

  /// A palavra que vai no campo `acao` da resposta.
  final String wire;
}
