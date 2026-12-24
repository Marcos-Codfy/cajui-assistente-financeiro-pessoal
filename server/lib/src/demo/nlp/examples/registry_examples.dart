/// Frases de treino dos pedidos de cadastro: cartão, parcela que já vinha
/// sendo paga, dívida e conta fixa. Nomes e valores inventados.
const registerItemExamples = [
  'cadastra um cartão novo chamado Sabiá, fecha dia 2 e vence dia 9',
  'cadastrar cartão Tucano com limite de 2500',
  'adiciona meu cartão novo, fechamento 28 e vencimento 6',
  'quero cadastrar um cartão',
  'abri um cartão novo no banco, vence todo dia 15',
  'inclui o cartão de crédito Lobo-guará',
  'comprei uma geladeira no cartão em 12 vezes de 210, já paguei 5',
  'parcelei um celular em 10x de 180 e estou na sexta parcela',
  'tenho uma compra parcelada antiga no cartão, faltam 4 parcelas',
  'coloca a parcela do sofá, 8 vezes de 95, 2 pagas',
  'registra a parcela da bicicleta no cartão',
  'cadastra uma dívida com o Banco Araçá de 24 parcelas de 310',
  'peguei um empréstimo de 12 parcelas de 260 com a cooperativa',
  'fiz um financiamento da moto em 36 vezes de 420',
  'devo 700 para meu primo',
  'estou devendo 1500 na oficina',
  'tenho uma dívida de 900 com a loja de roupa',
  'adiciona essa dívida: tia Lurdes, 400',
  'cadastra a conta fixa de internet, 99 por mês, todo dia 12',
  'adiciona a assinatura do jornal de 25 todo mês',
  'assinei um streaming de 32 por mês',
  'inclui a mensalidade da natação, 140, vence dia 7',
  'cadastra o condomínio, 380 todo dia 10',
  'nova conta fixa: escola 650 dia 5',
];

/// Corrigir um item do cadastro.
const correctItemExamples = [
  'o limite do cartão agora é 4000',
  'muda o vencimento do cartão para o dia 14',
  'o cartão passou a fechar dia 27',
  'corrige o fechamento do cartão, é dia 1',
  'troca o nome do cartão para Sabiá',
  'muda a cor do cartão para verde',
  'aumentaram meu limite para 5 mil no cartão',
  'a parcela do sofá na verdade é 98',
  'corrige a parcela da geladeira para 215',
  'o empréstimo tem 24 parcelas, não 20',
  'a dívida do banco agora vence dia 18',
  'corrige o valor da parcela do financiamento para 430',
  'a cooperativa quita o empréstimo por 1800',
  'o aluguel subiu para 1350',
  'a internet aumentou, agora é 109 por mês',
  'a conta de luz passou a vencer dia 22',
  'reajustaram a escola para 690',
  'altera a mensalidade da natação para 150',
  'atualiza o valor da assinatura do jornal para 28',
];

/// Apagar um item ou encerrar uma conta fixa.
const removeItemExamples = [
  'apaga o cartão Tucano do cadastro',
  'exclui meu cartão antigo',
  'não uso mais esse cartão, remove ele',
  'tira a parcela do sofá do cadastro',
  'remove a parcela da geladeira',
  'exclui a dívida da oficina',
  'apaga o empréstimo da cooperativa',
  'deleta essa dívida, foi cadastrada errado',
  'encerra a assinatura do jornal',
  'cancelei a assinatura do streaming',
  'encerra a conta fixa da internet',
  'não pago mais a natação, tira das contas fixas',
  'remove o condomínio das contas do mês todo',
];

/// Devolver o que foi apagado ou desfazer a última correção.
const restoreItemExamples = [
  'devolve o cartão Tucano',
  'traz de volta o cartão que eu apaguei',
  'recupera a dívida da oficina',
  'desfaz a exclusão do cartão',
  'restaura a conta fixa da internet',
  'volta com a assinatura do jornal',
  'desfaz a última mudança no cartão',
  'recupera a parcela do sofá',
];
