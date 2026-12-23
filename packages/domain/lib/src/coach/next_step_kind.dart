/// O que fazer agora, do mais urgente para o menos (RN-1151).
enum NextStepKind {
  /// Pagar a conta que já venceu.
  payLate,

  /// Confirmar que a conta em aberto já foi paga: há um lançamento parecido
  /// com ela (RN-1135).
  confirmPayment,

  /// Resolver o que falta para as contas do mês.
  coverShortfall,

  /// Contar quanto há no banco: sem isso, os números são parciais.
  informBalance,

  /// Conferir um combinado que chegou ao dia.
  reviewAgreement,

  /// Separar a conta que vence nos próximos dias.
  payNext,

  /// Olhar a categoria que mais subiu.
  watchCategory,

  /// Guardar o valor do mês para a meta.
  saveForGoal,

  /// Nada pede atenção.
  carryOn,
}
