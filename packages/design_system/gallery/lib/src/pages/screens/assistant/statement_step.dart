/// O que a Juju pede agora na conversa do extrato, na ordem do app: o
/// cartão e as parcelas primeiro, porque mudam o que os blocos dizem; o
/// bloco; as linhas em correção; as dúvidas, uma a uma; o que já estava no
/// Cajui; e o convite a lançar.
enum StatementStep {
  /// "As compras no cartão deste extrato são de qual cartão?"
  card,

  /// As parcelas de outros meses, de uma vez.
  installments,

  /// "Mercado — 12 compras… Confere?"
  block,

  /// Uma compra do bloco, depois de "Corrigir".
  correction,

  /// O Pix em dúvida: o que foi?
  kind,

  /// A categoria do Pix que virou gasto.
  pixCategory,

  /// A categoria em dúvida.
  category,

  /// O que já estava no Cajui.
  already,

  /// Tudo conferido: falta só lançar.
  ready,

  /// Lançado: "Fica assim?".
  done,
}
