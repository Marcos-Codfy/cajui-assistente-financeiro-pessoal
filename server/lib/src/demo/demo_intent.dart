/// O que a pessoa pediu à Juju de demonstração.
///
/// Quem decide qual é o pedido é um `IntentClassifier`; este enum é só o
/// vocabulário comum entre quem lê a frase e quem responde.
enum DemoIntent {
  /// Oi, ajuda, o que você faz.
  help,

  /// Pergunta de conceito: "o que é sobra?", "cartão conta como gasto?".
  concept,

  /// Cancelar ou desfazer um lançamento.
  cancel,

  /// Corrigir valor, data ou forma de um lançamento.
  correct,

  /// Trocar a categoria de um lançamento.
  recategorize,

  /// Dinheiro que entrou: salário, vale, avulso.
  income,

  /// Pagar parte de uma dívida do cadastro.
  debt,

  /// Gasto novo.
  expense,

  /// Pagar uma conta do mês pelo nome, sem dizer o valor: "paguei Aluguel".
  payBill,

  /// O que ainda falta pagar no mês.
  dueBills,

  /// Os lançamentos do mês.
  list,

  /// Pergunta sobre os números do mês.
  numbers,

  /// Guardar no cadastro um cartão, parcela, dívida ou conta fixa.
  registerItem,

  /// Corrigir um item do cadastro: limite, dia, valor, nome.
  correctItem,

  /// Apagar um item do cadastro ou encerrar uma conta fixa.
  removeItem,

  /// Devolver um item apagado ou desfazer a última correção dele.
  restoreItem,

  /// Nada que a demonstração reconheça, ou leitura sem confiança bastante.
  unknown,
}
