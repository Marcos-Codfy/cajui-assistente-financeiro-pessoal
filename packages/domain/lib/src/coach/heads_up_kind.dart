/// O que a Juju avisa sem ninguém perguntar (RN-1208).
enum HeadsUpKind {
  /// Uma conta vence hoje ou amanhã, ou já venceu.
  billDue,

  /// A fatura de um cartão fecha hoje ou amanhã.
  cardCloses,

  /// Uma conta paga neste mês veio bem mais cara que no mês passado.
  billRose,
}
