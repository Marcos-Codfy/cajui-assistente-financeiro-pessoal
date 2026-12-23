/// De onde vem o que falta pagar (RN-1134).
enum ObligationKind {
  /// Uma conta fixa ou assinatura de "Minhas contas".
  bill,

  /// A parcela de uma dívida.
  debt,

  /// A fatura de um cartão.
  statement,

  /// O dízimo do que entrou.
  tithe,
}
