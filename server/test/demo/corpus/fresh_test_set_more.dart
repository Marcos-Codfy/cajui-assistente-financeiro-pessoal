import 'package:server/src/demo/demo_intent.dart';

import 'labeled_phrase.dart';

/// A segunda metade do teste novo (`freshTestSet`): dívida, gasto, conta
/// paga, contas a pagar, lista, números e o que a Juju não faz.
const List<LabeledPhrase> freshTestMore = [
  ..._debt,
  ..._expense,
  ..._payBill,
  ..._dueBills,
  ..._list,
  ..._numbers,
  ..._unknown,
];

const DemoIntent _d = DemoIntent.debt;
const _debt = <LabeledPhrase>[
  LabeledPhrase(
    'paguei mais 200 pro banco do bairro do emprestimo',
    _d,
    amount: 20000,
  ),
  LabeledPhrase('devolvi 50 pro tio zé', _d, amount: 5000),
  LabeledPhrase('abatendo 300 da divida hj', _d, amount: 30000),
  LabeledPhrase(
    'Efetuei o pagamento de 180 reais referente ao empréstimo',
    _d,
    amount: 18000,
  ),
  LabeledPhrase(
    'mandei 70 conto pro tio ze, desconta da divida',
    _d,
    amount: 7000,
  ),
  LabeledPhrase('amortizar 1000 do financiamento', _d, amount: 100000),
  LabeledPhrase(
    'quitei mais uma parcela do emprestimo, 320',
    _d,
    amount: 32000,
  ),
  LabeledPhrase(
    'dei uma adiantada de 400 na divida do banco',
    _d,
    amount: 40000,
  ),
  LabeledPhrase('paguei o tio zé, 150', _d, amount: 15000),
  LabeledPhrase('tira 90 do que eu devo', _d, amount: 9000),
  LabeledPhrase('acertei 250 com o banco do bairro', _d, amount: 25000),
];

const DemoIntent _e = DemoIntent.expense;
const _expense = <LabeledPhrase>[
  LabeledPhrase('comprei pão e leite, deu 14 reais', _e, amount: 1400),
  LabeledPhrase(
    'gastei uns 80 conto no mercadinho',
    _e,
    amount: 8000,
    category: 'groceries',
  ),
  LabeledPhrase(
    'Fui à farmácia e gastei 27,50 em remédios',
    _e,
    amount: 2750,
    category: 'health',
  ),
  LabeledPhrase('torrei 200 no shopping', _e, amount: 20000),
  LabeledPhrase(
    'abasteci 150 de gasolina ontem',
    _e,
    amount: 15000,
    category: 'transport',
    date: '2026-11-19',
  ),
  LabeledPhrase(
    'pizza 65 no cartao',
    _e,
    amount: 6500,
    category: 'eating-out',
    payment: 'card-ipe',
  ),
  LabeledPhrase(
    'deixei 30 na feira hoje cedo',
    _e,
    amount: 3000,
    category: 'street-market',
  ),
  LabeledPhrase('cinema 48', _e, amount: 4800, category: 'leisure'),
  LabeledPhrase(
    'comprei uma panela de 120 em 3 vezes',
    _e,
    amount: 12000,
    category: 'home',
  ),
  LabeledPhrase(
    'paguei 15 de estacionamento no pix',
    _e,
    amount: 1500,
    category: 'transport',
    payment: 'pix',
  ),
  LabeledPhrase(
    'gastei vinte e cinco reais no açougue',
    _e,
    amount: 2500,
    category: 'butcher',
  ),
  LabeledPhrase(
    'pastel e caldo de cana, 18 no dinheiro',
    _e,
    amount: 1800,
    payment: 'dinheiro',
  ),
];

const DemoIntent _p = DemoIntent.payBill;
const _payBill = <LabeledPhrase>[
  LabeledPhrase('acabei de quitar a conta de agua', _p),
  LabeledPhrase('paguei a luz hj', _p),
  LabeledPhrase('a conta da internet foi paga ontem', _p),
  LabeledPhrase('Já efetuei o pagamento do aluguel deste mês', _p),
  LabeledPhrase('condominio pago', _p),
  LabeledPhrase('pode marcar a netflix como paga', _p),
  LabeledPhrase('paguei o boleto do aluguel', _p),
  LabeledPhrase('quitei a energia', _p),
  LabeledPhrase('pago o gas', _p),
  LabeledPhrase('dei baixa na conta de luz', _p),
  LabeledPhrase('paguei o spotify desse mes', _p),
];

const DemoIntent _b = DemoIntent.dueBills;
const _dueBills = <LabeledPhrase>[
  LabeledPhrase('tem boleto pra vencer?', _b),
  LabeledPhrase('Quais são as contas que ainda estão em aberto?', _b),
  LabeledPhrase('oq ainda falta eu pagar esse mes', _b),
  LabeledPhrase('alguma conta atrasada?', _b),
  LabeledPhrase('me fala as contas que vencem nos proximos dias', _b),
  LabeledPhrase('to devendo alguma conta?', _b),
  LabeledPhrase('lista das contas pendentes', _b),
  LabeledPhrase('o que vence amanhã?', _b),
  LabeledPhrase('ainda tem coisa pra pagar?', _b),
  LabeledPhrase('quais pagamentos estão pendentes', _b),
  LabeledPhrase('quanto falta pagar de conta', _b),
];

const DemoIntent _l = DemoIntent.list;
const _list = <LabeledPhrase>[
  LabeledPhrase('me mostra tudo que eu gastei', _l),
  LabeledPhrase('quero ver meus lançamentos, por favor', _l),
  LabeledPhrase('cade minhas despesas', _l),
  LabeledPhrase('lista de gastos', _l),
  LabeledPhrase('o que eu comprei essa semana?', _l),
  LabeledPhrase('puxa o extrato', _l),
  LabeledPhrase('quais foram as ultimas compras', _l),
  LabeledPhrase('mostra o que saiu da conta', _l),
  LabeledPhrase('Gostaria de visualizar as despesas lançadas no mês', _l),
  LabeledPhrase('manda aí meus gastos recentes', _l),
  LabeledPhrase('o que tem lançado até agora', _l),
];

const DemoIntent _n = DemoIntent.numbers;
const _numbers = <LabeledPhrase>[
  LabeledPhrase('quanto ainda posso gastar?', _n),
  LabeledPhrase('como tá meu saldo', _n),
  LabeledPhrase('quanto eu ja torrei esse mes', _n),
  LabeledPhrase('quanto foi de mercado até agora', _n),
  LabeledPhrase('qual é a minha renda total', _n),
  LabeledPhrase('tô no vermelho?', _n),
  LabeledPhrase('Quanto me resta para terminar o mês?', _n),
  LabeledPhrase('quanto ainda tem no vale', _n),
  LabeledPhrase('quanto gastei com transporte', _n),
  LabeledPhrase('como estão as finanças da casa', _n),
  LabeledPhrase('quantos reais faltam para o mês fechar', _n),
  LabeledPhrase('qual o total das assinaturas', _n),
];

const DemoIntent _u = DemoIntent.unknown;
const _unknown = <LabeledPhrase>[
  LabeledPhrase('qual a previsão do tempo pra palmas', _u),
  LabeledPhrase('me conta uma história', _u),
  LabeledPhrase('quem descobriu o brasil', _u),
  LabeledPhrase('vale a pena comprar bitcoin?', _u),
  LabeledPhrase('qual o melhor cartão de crédito pra pedir', _u),
  LabeledPhrase('faz uma receita de bolo', _u),
  LabeledPhrase('quanto é 15 vezes 3', _u),
  LabeledPhrase('que horas são', _u),
  LabeledPhrase('me indica uma série', _u),
  LabeledPhrase('quem é o presidente', _u),
  LabeledPhrase('toca uma música', _u),
  LabeledPhrase('como faço pra ficar rico', _u),
];
