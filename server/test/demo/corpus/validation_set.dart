import 'package:server/src/demo/demo_intent.dart';

import 'labeled_phrase.dart';

typedef _P = LabeledPhrase;

/// A parte VALIDAÇÃO: é olhando para ela que se ajustam o limite de
/// confiança, os pesos e as palavras vazias. As frases dizem o mesmo que as
/// de treino com outras palavras, gírias e erros de digitação. Tudo
/// inventado.
const validationSet = <LabeledPhrase>[
  // Cumprimento e ajuda.
  _P('e aí juju, beleza?', DemoIntent.help),
  _P('preciso de ajuda', DemoIntent.help),
  _P('oii, o que dá pra fazer aqui?', DemoIntent.help),
  _P('como te uso?', DemoIntent.help),
  _P('boa tarde! me explica o que vc faz', DemoIntent.help),
  // Conceito.
  _P('o que quer dizer sobra ou falta?', DemoIntent.concept),
  _P('compra no cartão entra como gasto?', DemoIntent.concept),
  _P('o vale entra na minha renda?', DemoIntent.concept),
  _P('qual a diferença entre o previsto e o que já saiu?', DemoIntent.concept),
  _P('quando o app sincroniza com o servidor?', DemoIntent.concept),
  // Cancelar.
  _P('cancela esse último aí', DemoIntent.cancel, target: 'e-1'),
  _P('apaga o uber', DemoIntent.cancel, target: 'e-3'),
  _P('lancei o mercado duas vezes, tira um', DemoIntent.cancel, target: 'e-2'),
  _P('exclui o da farmácia de quarta', DemoIntent.cancel, target: 'e-4'),
  _P('desfaz o lançamento de 54,90', DemoIntent.cancel, target: 'e-5'),
  // Corrigir.
  _P('ops, era 13', DemoIntent.correct, amount: 1300, target: 'e-1'),
  _P(
    'o uber foi 21, não 18,40',
    DemoIntent.correct,
    amount: 2100,
    target: 'e-3',
  ),
  _P(
    'na real foi anteontem',
    DemoIntent.correct,
    date: '2026-11-18',
    target: 'e-1',
  ),
  _P(
    'o do mercado foi no débito',
    DemoIntent.correct,
    payment: 'debito',
    target: 'e-2',
  ),
  _P(
    'errei o valor, o certo é trinta',
    DemoIntent.correct,
    amount: 3000,
    target: 'e-1',
  ),
  // Trocar a categoria.
  _P(
    'muda pra mercado',
    DemoIntent.recategorize,
    category: 'groceries',
    target: 'e-1',
  ),
  _P(
    'coloca o uber em lazer',
    DemoIntent.recategorize,
    category: 'leisure',
    target: 'e-3',
  ),
  _P(
    'troca a categoria pra saúde',
    DemoIntent.recategorize,
    category: 'health',
    target: 'e-1',
  ),
  _P(
    'na vdd era hortifruti',
    DemoIntent.recategorize,
    category: 'produce',
    target: 'e-1',
  ),
  _P(
    'passa a farmácia pra casa',
    DemoIntent.recategorize,
    category: 'home',
    target: 'e-4',
  ),
  // Entrada.
  _P('caiu meu salário, 3.150', DemoIntent.income, amount: 315000),
  _P('recebi cento e vinte de um bico', DemoIntent.income, amount: 12000),
  _P('a Ana recebeu 2900 de salário', DemoIntent.income, amount: 290000),
  _P('entrou 450 no vale alimentação', DemoIntent.income, amount: 45000),
  _P('me pagaram 75 pelo frete', DemoIntent.income, amount: 7500),
  // Dívida.
  _P('abati 300 da dívida com o banco', DemoIntent.debt, amount: 30000),
  _P('paguei 180 pro tio zé do empréstimo', DemoIntent.debt, amount: 18000),
  _P(
    'mandei 250 pra amortizar o financiamento',
    DemoIntent.debt,
    amount: 25000,
  ),
  _P('quitei mais 100 da dívida', DemoIntent.debt, amount: 10000),
  _P('dei 60 conto no empréstimo', DemoIntent.debt, amount: 6000),
  // Gasto.
  _P(
    'gastei trinta conto na padaria',
    DemoIntent.expense,
    amount: 3000,
    category: 'bakery',
  ),
  _P(
    'uns 50 pila de gasolina no débito',
    DemoIntent.expense,
    amount: 5000,
    category: 'transport',
    payment: 'debito',
  ),
  _P(
    'comprei remedio na drogasil 27,80',
    DemoIntent.expense,
    amount: 2780,
    category: 'health',
  ),
  _P(
    'rachei a pizza, deu 35 pra mim',
    DemoIntent.expense,
    amount: 3500,
    category: 'eating-out',
  ),
  _P(
    'torrei 120 no shopping em roupa no cartão em 2x',
    DemoIntent.expense,
    amount: 12000,
    category: 'leisure',
    payment: 'card-ipe',
  ),
  _P(
    'mercado 230 ontem no vale',
    DemoIntent.expense,
    amount: 23000,
    category: 'groceries',
    date: '2026-11-19',
    payment: 'vale',
  ),
  _P(
    'paguei 15 no estacionamento sexta passada',
    DemoIntent.expense,
    amount: 1500,
    category: 'transport',
    date: '2026-11-13',
  ),
  _P(
    '45 na feirinha',
    DemoIntent.expense,
    amount: 4500,
    category: 'street-market',
  ),
  _P(
    'gastei 89,90 na farmacai',
    DemoIntent.expense,
    amount: 8990,
    category: 'health',
  ),
  // Pagar conta do mês.
  _P('paguei o aluguel hoje', DemoIntent.payBill),
  _P('conta de luz paga', DemoIntent.payBill),
  _P('já quitei a internet desse mês', DemoIntent.payBill),
  _P('acabei de pagar a água no pix', DemoIntent.payBill, payment: 'pix'),
  _P('paguei a luz ontem', DemoIntent.payBill, date: '2026-11-19'),
  // Contas a pagar.
  _P('tem boleto vencendo?', DemoIntent.dueBills),
  _P('o que ainda falta pagar no mês', DemoIntent.dueBills),
  _P('quais as contas pendentes', DemoIntent.dueBills),
  _P('tô devendo alguma conta?', DemoIntent.dueBills),
  _P('vencimentos do mês', DemoIntent.dueBills),
  // Lançamentos.
  _P('me mostra o que eu gastei', DemoIntent.list),
  _P('quero ver meus lançamentos', DemoIntent.list),
  _P('lista dos gastos', DemoIntent.list),
  _P('quais compras eu fiz esse mês', DemoIntent.list),
  _P('histórico', DemoIntent.list),
  // Números do mês.
  _P('quanto me sobra?', DemoIntent.numbers),
  _P('quanto foi de restaurante?', DemoIntent.numbers),
  _P('como tá meu mês', DemoIntent.numbers),
  _P('quanto entrou de renda', DemoIntent.numbers),
  _P('quanto resta no vale?', DemoIntent.numbers),
  // Fora do assunto.
  _P('qual o resultado do jogo', DemoIntent.unknown),
  _P('me fala do clima', DemoIntent.unknown),
  _P('conta uma história', DemoIntent.unknown),
  _P('em quem eu voto?', DemoIntent.unknown),
  _P('devo comprar bitcoin?', DemoIntent.unknown),
];
