/// Frases de treino da rodada 4 para dinheiro que entra e que sai: renda,
/// dívida, gasto novo e conta paga.
///
/// Valores com gíria ("conto", "grana"), por extenso e com "dinheiro" no
/// meio, para essa palavra pesar nos pedidos em que ela de fato aparece.
const moreIncomeExamples = [
  'entrou um dinheiro de 200 do freela',
  'recebi 1500 de salário hoje',
  'caiu meu salário, 2700',
  'ganhei 30 reais de gorjeta',
  'chegou 500 de pensão',
  'recebi a restituição do imposto, 800',
  'o salário do beto caiu, 3300',
  'pingou 90 de cashback',
  'me pagaram 400 pelo conserto',
  'entrou 1.200 de aluguel do quartinho',
  'recebi oitocentos reais de comissão',
  'caiu o vale, 700',
  'depositaram meu pagamento, 2.200',
  'ganhei uma grana de 60 vendendo roupa',
  'recebi dinheiro do meu irmão, 100',
  'entrada de 250 de serviço extra',
];

/// Pagar parte de uma dívida do cadastro.
const moreDebtExamples = [
  'paguei 100 do empréstimo',
  'abati 80 na dívida do tio zé',
  'mandei 300 pro banco pra abater',
  'amortizei 200 do financiamento do carro',
  'paguei uma parcela de 350 do empréstimo',
  'acertei 60 com o tio zé',
  'devolvi 150 do que peguei emprestado',
  'quero abater 500 da dívida',
  'paguei 220 da dívida',
  'transferi 90 pro banco do bairro pra quitar a dívida',
  'mais 40 pago pro tio zé',
  'abatimento de 130 no empréstimo',
  'paguei duzentos do financiamento',
  'dei 75 pro banco da dívida',
  'quitei 1000 do empréstimo',
  'reduz 300 da minha dívida',
];

/// Gasto novo.
const moreExpenseExamples = [
  'gastei 40 no mercado no dinheiro',
  'paguei 25 em dinheiro no lanche',
  'comprei um sapato de 180',
  'almocei, deu 28',
  'gastei trinta reais com lanche',
  'uber de 22',
  'farmácia 47,80',
  'cerveja com os amigos, 60',
  'comprei ração do cachorro por 90',
  'gastei 15 conto de pão',
  'botei 100 de gasolina',
  'paguei 12 de passagem',
  'comprei um presente de 70 no cartão',
  'mercado deu 230 hoje',
  'gastei 50 na feira no pix',
  'lanche na escola das crianças, 20',
  'comprei um celular de 1500 em 10x',
  'saiu 35 de corte de cabelo',
  'paguei 18 de pedágio',
  'gastei 8 reais de sorvete, não precisava',
];

/// Pagar uma conta do mês pelo nome, sem dizer o valor.
const morePayBillExamples = [
  'paguei a internet',
  'a conta de água tá paga',
  'já paguei o condomínio',
  'marca o aluguel como pago',
  'paguei a fatura da luz',
  'quitei o aluguel',
  'paguei a netflix hoje',
  'paguei o boleto da internet',
  'o gás já foi pago',
  'pagamento do aluguel feito',
  'paguei o condomínio ontem',
  'paguei energia',
  'a água foi paga',
  'pode dar como pago o aluguel',
];
