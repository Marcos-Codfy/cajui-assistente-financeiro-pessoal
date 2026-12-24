/// As telas a que o celular da Visão geral sabe ir: uma para cada porta do
/// app que tem réplica na gallery.
///
/// Fica separado de quem desenha as telas para que elas só digam "quero ir
/// para os Lançamentos", sem saber qual réplica é montada lá.
enum DemoRoute {
  /// A aba Conversar, com a Juju.
  juju,

  /// A aba Painel.
  panel,

  /// Os ajustes, pelo ícone do alto do Painel.
  settings,

  /// A ajuda "Como o Cajui conta".
  help,

  /// A chave de acesso.
  accessKey,

  /// Os lançamentos do mês.
  entries,

  /// A busca aberta nos lançamentos.
  entriesSearch,

  /// O detalhe de um lançamento.
  entryDetail,

  /// O detalhe com o cancelamento armado.
  entryCancel,

  /// O registro de um estorno.
  reversal,

  /// O formulário de gasto em branco, pelo "Gastei".
  newSpend,

  /// O formulário já preenchido, pelo "Corrigir".
  editSpend,

  /// O "Recebi".
  income,

  /// Meu dinheiro.
  money,

  /// "Paguei", numa conta.
  payBill,

  /// O relatório da semana.
  report,

  /// As metas.
  goals,

  /// O que a Juju sabe.
  notes,

  /// O Meu mês, em "Para onde foi".
  month,

  /// O Meu mês, em "A conta".
  monthStatement,

  /// Minhas contas.
  myBills,

  /// Um salário já cadastrado.
  salary,

  /// O cadastro de um salário novo.
  newSalary,

  /// O vale que entra por mês.
  voucherMonth,

  /// O saldo do vale.
  voucher,

  /// O mês a mês.
  history,

  /// A lista de cartões.
  cards,

  /// O cadastro de um cartão novo.
  newCard,

  /// Um cartão já cadastrado, para corrigir ou apagar.
  editCard,

  /// A fatura do cartão.
  statement,

  /// O pagamento da fatura.
  payment,

  /// Uma compra parcelada nova.
  newInstallment,

  /// Uma compra parcelada já cadastrada.
  editInstallment,

  /// As dívidas.
  debts,

  /// Uma dívida aberta por inteiro.
  debtDetail,

  /// Uma dívida já quitada.
  paidDebt,

  /// O cadastro de uma dívida nova.
  newDebt,

  /// Uma dívida já cadastrada, para corrigir ou apagar.
  editDebt,
}
