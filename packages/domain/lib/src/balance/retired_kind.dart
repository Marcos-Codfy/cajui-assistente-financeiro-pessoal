/// O que a pessoa pode apagar do cadastro sem apagar o passado (RN-350).
enum RetiredKind {
  /// Um cartão de crédito.
  card,

  /// Uma dívida, inclusive a parcela de cartão anterior ao app.
  debt,
}
