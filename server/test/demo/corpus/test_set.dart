import 'package:server/src/demo/demo_intent.dart';

import 'labeled_phrase.dart';

typedef _P = LabeledPhrase;

/// A parte TESTE: escrita junto com as outras, antes de qualquer ajuste, e
/// rodada uma vez só, no fim. Nada no classificador é mudado olhando para
/// ela; é a medida honesta de como a Juju lê frase que nunca viu. Tudo
/// inventado.
const testSet = <LabeledPhrase>[
  // Cumprimento e ajuda.
  _P('olá!', DemoIntent.help),
  _P('socorro, não sei usar', DemoIntent.help),
  _P('juju, quais são suas funções?', DemoIntent.help),
  _P('bom diaa', DemoIntent.help),
  _P('me dá uns exemplos do que posso falar', DemoIntent.help),
  // Conceito.
  _P('por que o vale não soma com o dinheiro?', DemoIntent.concept),
  _P('a fatura do cartão é despesa?', DemoIntent.concept),
  _P('o que é já gasto?', DemoIntent.concept),
  _P('como o cajui calcula a renda?', DemoIntent.concept),
  _P('o que são os gastos do mês?', DemoIntent.concept),
  // Cancelar.
  _P('apaga o último lançamento', DemoIntent.cancel, target: 'e-1'),
  _P('cancela a farmácia', DemoIntent.cancel, target: 'e-4'),
  _P('remove o bar da sexta passada', DemoIntent.cancel, target: 'e-6'),
  _P('esse de 18,40 tá duplicado, exclui', DemoIntent.cancel, target: 'e-3'),
  _P('desfaz o mercado', DemoIntent.cancel, target: 'e-2'),
  // Corrigir.
  _P('o certo era 14,50', DemoIntent.correct, amount: 1450, target: 'e-1'),
  _P('a padaria foi 10 reais', DemoIntent.correct, amount: 1000, target: 'e-1'),
  _P('o de 30 era 33', DemoIntent.correct, amount: 3300, target: 'e-4'),
  _P('foi no crédito', DemoIntent.correct, payment: 'card-ipe', target: 'e-1'),
  _P(
    'o mercado foi anteontem',
    DemoIntent.correct,
    date: '2026-11-18',
    target: 'e-2',
  ),
  // Trocar a categoria.
  _P(
    'muda o uber pra lazer',
    DemoIntent.recategorize,
    category: 'leisure',
    target: 'e-3',
  ),
  _P(
    'era açougue',
    DemoIntent.recategorize,
    category: 'butcher',
    target: 'e-1',
  ),
  _P(
    'troca pra casa',
    DemoIntent.recategorize,
    category: 'home',
    target: 'e-1',
  ),
  _P(
    'categoria certa é transporte',
    DemoIntent.recategorize,
    category: 'transport',
    target: 'e-1',
  ),
  _P(
    'joga o ifood em lazer',
    DemoIntent.recategorize,
    category: 'leisure',
    target: 'e-5',
  ),
  // Entrada.
  _P(
    'recebi dois mil e quinhentos de salário',
    DemoIntent.income,
    amount: 250000,
  ),
  _P('caiu 3 mil do salário do beto', DemoIntent.income, amount: 300000),
  _P('ganhei 40 reais de presente', DemoIntent.income, amount: 4000),
  _P('entrou o vale de 600', DemoIntent.income, amount: 60000),
  _P('depositaram 1.250,00 pra mim', DemoIntent.income, amount: 125000),
  // Dívida.
  _P('abati 400 do banco do bairro', DemoIntent.debt, amount: 40000),
  _P('amortizei 150', DemoIntent.debt, amount: 15000),
  _P('paguei 90 da dívida do tio zé', DemoIntent.debt, amount: 9000),
  _P('quitei 75 do empréstimo', DemoIntent.debt, amount: 7500),
  _P('dei mais 200 pra dívida', DemoIntent.debt, amount: 20000),
  // Gasto.
  _P('gastei 18 no pão', DemoIntent.expense, amount: 1800, category: 'bakery'),
  _P(
    'meti 70 de ifood ontem',
    DemoIntent.expense,
    amount: 7000,
    category: 'eating-out',
    date: '2026-11-19',
  ),
  _P(
    'netflix 55,90 no cartão jabuti',
    DemoIntent.expense,
    amount: 5590,
    category: 'subscriptions',
    payment: 'card-jabuti',
  ),
  _P(
    'larguei 200 no açogue',
    DemoIntent.expense,
    amount: 20000,
    category: 'butcher',
  ),
  _P(
    'comprei carne, 64 reais e 30 centavos',
    DemoIntent.expense,
    amount: 6430,
    category: 'butcher',
  ),
  _P(
    'gastei vinte e cinco na farmácia no dinheiro',
    DemoIntent.expense,
    amount: 2500,
    category: 'health',
    payment: 'dinheiro',
  ),
  _P(
    'uber de 23 anteontem',
    DemoIntent.expense,
    amount: 2300,
    category: 'transport',
    date: '2026-11-18',
  ),
  _P(
    'paguei 1.200 no celular em 10x no ipê',
    DemoIntent.expense,
    amount: 120000,
    payment: 'card-ipe',
  ),
  // Pagar conta do mês.
  _P('paguei a conta de água', DemoIntent.payBill),
  _P('aluguel pago', DemoIntent.payBill),
  _P('já paguei a energia', DemoIntent.payBill),
  _P('paguei a internet no débito', DemoIntent.payBill, payment: 'debito'),
  _P('quitei o gás hoje', DemoIntent.payBill),
  // Contas a pagar.
  _P('falta pagar o quê?', DemoIntent.dueBills),
  _P('contas vencidas', DemoIntent.dueBills),
  _P('quais contas ainda estão em aberto', DemoIntent.dueBills),
  _P('tem algo pra vencer?', DemoIntent.dueBills),
  _P('o que vence esse mês', DemoIntent.dueBills),
  // Lançamentos.
  _P('meus lançamentos do mês', DemoIntent.list),
  _P('o que saiu da conta este mês', DemoIntent.list),
  _P('mostra tudo que lancei', DemoIntent.list),
  _P('gastos recentes', DemoIntent.list),
  _P('lista minhas compras', DemoIntent.list),
  // Números do mês.
  _P('quanto falta pra fechar o mês', DemoIntent.numbers),
  _P('qual minha sobra', DemoIntent.numbers),
  _P('quanto gastei de transporte', DemoIntent.numbers),
  _P('como estão as finanças', DemoIntent.numbers),
  _P('quanto tenho de renda esse mês', DemoIntent.numbers),
  // Fora do assunto.
  _P('quem é o presidente?', DemoIntent.unknown),
  _P('me ensina a cozinhar arroz', DemoIntent.unknown),
  _P('qual ação vai subir?', DemoIntent.unknown),
  _P('toca uma música', DemoIntent.unknown),
  _P('quantos anos você tem?', DemoIntent.unknown),
];
