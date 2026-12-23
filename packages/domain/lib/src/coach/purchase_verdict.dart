/// Se uma compra cabe (RN-1153).
enum PurchaseVerdict {
  /// Cabe, e as contas do mês continuam cobertas.
  fits,

  /// Só cabe contando com o salário que ainda não caiu.
  waitsForIncome,

  /// Com ela, falta dinheiro para as contas do mês.
  leavesBillsShort,

  /// O dinheiro de hoje não paga a compra.
  notEnough,
}
