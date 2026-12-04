import 'package:server/src/demo/demo_intent.dart';

import 'fresh_test_set_more.dart';
import 'labeled_phrase.dart';

/// O TESTE NOVO (BL-132), escrito na rodada 4 antes de qualquer frase de
/// treino nova e antes de qualquer execução sobre ele.
///
/// Usa outras vozes que não a do treino: a pessoa idosa e formal, o jovem
/// com gíria, quem digita sem acento e com erro, e a frase longa com
/// contexto. Roda uma vez só, no fim da rodada, com
/// `DEMO_EVAL_SPLIT=fresh`. Valores e nomes inventados.
final List<LabeledPhrase> freshTestSet = [
  ..._help,
  ..._concept,
  ..._cancel,
  ..._correct,
  ..._recategorize,
  ..._income,
  ...freshTestMore,
];

const DemoIntent _h = DemoIntent.help;
const _help = <LabeledPhrase>[
  LabeledPhrase(
    'Boa tarde, minha filha. Como é que eu uso esse aplicativo?',
    _h,
  ),
  LabeledPhrase('eae juju beleza', _h),
  LabeledPhrase('oi sumida kkk', _h),
  LabeledPhrase('preciso de uma mãozinha aqui', _h),
  LabeledPhrase('nao sei mexer nisso, me explica', _h),
  LabeledPhrase('o que da pra pedir pra vc?', _h),
  LabeledPhrase('Com licença, a senhora poderia me orientar?', _h),
  LabeledPhrase('salve', _h),
  LabeledPhrase('me da uns exemplos do que eu posso escrever', _h),
  LabeledPhrase('tô perdido, por onde começo', _h),
  LabeledPhrase('olá, bom dia, tudo certo por aí?', _h),
  LabeledPhrase('quais as funções dessa assistente', _h),
];

const DemoIntent _k = DemoIntent.concept;
const _concept = <LabeledPhrase>[
  LabeledPhrase('Gostaria de entender o que significa essa tal de sobra', _k),
  LabeledPhrase('pq o cartao nao aparece como gasto?', _k),
  LabeledPhrase('vale refeição entra junto com o salário na conta?', _k),
  LabeledPhrase('me explica como funciona essa parte de fatura', _k),
  LabeledPhrase('oq quer dizer já gasto', _k),
  LabeledPhrase('o app junta o dinheiro do vale com o resto?', _k),
  LabeledPhrase('pq logo no dia 1 já aparece um monte de gasto previsto?', _k),
  LabeledPhrase('qual a lógica que o cajui usa pra calcular o que sobra', _k),
  LabeledPhrase(
    'Minha neta disse que o cartão não é despesa. Isso procede?',
    _k,
  ),
  LabeledPhrase('diferença entre renda e salário aqui no app', _k),
  LabeledPhrase('como é feita a sincronizacao entre os celulares', _k),
];

const DemoIntent _c = DemoIntent.cancel;
const _cancel = <LabeledPhrase>[
  LabeledPhrase(
    'Juju, por gentileza, apague o último lançamento que eu fiz',
    _c,
    target: 'e-1',
  ),
  LabeledPhrase('apaga ai o uber', _c, target: 'e-3'),
  LabeledPhrase('lancei errado o mercado, some com ele', _c, target: 'e-2'),
  LabeledPhrase('cancela aquele da farmacia', _c, target: 'e-4'),
  LabeledPhrase('deleta o ifood pfv', _c, target: 'e-5'),
  LabeledPhrase('xi, duplicou, tira um', _c),
  LabeledPhrase('desfaz o ultimo q eu botei', _c, target: 'e-1'),
  LabeledPhrase(
    'esse gasto do bar nao existe, pode excluir',
    _c,
    target: 'e-6',
  ),
  LabeledPhrase('remove o de 12,50', _c, target: 'e-1'),
  LabeledPhrase(
    'quero anular o lançamento de ontem do mercado',
    _c,
    target: 'e-2',
  ),
  LabeledPhrase('nem era pra ter lançado isso, cancela', _c),
];

const DemoIntent _x = DemoIntent.correct;
const _correct = <LabeledPhrase>[
  LabeledPhrase('o uber foi 21 e não 18,40', _x, amount: 2100, target: 'e-3'),
  LabeledPhrase('Me enganei, o valor correto é 47 reais', _x, amount: 4700),
  LabeledPhrase('na real foi trinta e dois', _x, amount: 3200),
  LabeledPhrase(
    'o mercado foi anteontem, nao ontem',
    _x,
    date: '2026-11-18',
    target: 'e-2',
  ),
  LabeledPhrase(
    'paguei a farmacia no debito na vdd',
    _x,
    payment: 'debito',
    target: 'e-4',
  ),
  LabeledPhrase(
    'errei o valor do bar, foi 95',
    _x,
    amount: 9500,
    target: 'e-6',
  ),
  LabeledPhrase('arruma o ifood pra 49,90', _x, amount: 4990, target: 'e-5'),
  LabeledPhrase('o certo é 13 e cinquenta', _x, amount: 1350),
  LabeledPhrase('foi no dinheiro, nao no pix', _x, payment: 'dinheiro'),
  LabeledPhrase('coloquei o valor errado, era 11', _x, amount: 1100),
  LabeledPhrase('a data ta errada, foi quarta', _x, date: '2026-11-18'),
];

const DemoIntent _r = DemoIntent.recategorize;
const _recategorize = <LabeledPhrase>[
  LabeledPhrase(
    'esse ultimo é lanche, não padaria',
    _r,
    category: 'eating-out',
  ),
  LabeledPhrase(
    'bota o uber em transporte',
    _r,
    category: 'transport',
    target: 'e-3',
  ),
  LabeledPhrase(
    'a farmácia ficou em outra categoria, muda pra saúde',
    _r,
    category: 'health',
  ),
  LabeledPhrase(
    'reclassifica o ifood como restaurante',
    _r,
    category: 'eating-out',
    target: 'e-5',
  ),
  LabeledPhrase(
    'Por favor, mude a categoria desse gasto para Casa',
    _r,
    category: 'home',
  ),
  LabeledPhrase('isso aí era hortifruti', _r, category: 'produce'),
  LabeledPhrase(
    'categoria tá errada, joga pra feira',
    _r,
    category: 'street-market',
  ),
  LabeledPhrase('muda pra assinatura', _r, category: 'subscriptions'),
  LabeledPhrase(
    'esse foi açougue, arruma a categoria',
    _r,
    category: 'butcher',
  ),
  LabeledPhrase(
    'passa o mercado pra categoria casa',
    _r,
    category: 'home',
    target: 'e-2',
  ),
  LabeledPhrase('era pra estar em lazer', _r, category: 'leisure'),
];

const DemoIntent _i = DemoIntent.income;
const _income = <LabeledPhrase>[
  LabeledPhrase(
    'Recebi minha aposentadoria hoje, 1.412 reais',
    _i,
    amount: 141200,
  ),
  LabeledPhrase('caiu 2 mil de salário', _i, amount: 200000),
  LabeledPhrase(
    'entrou um dinheirinho de 75 da venda do bolo',
    _i,
    amount: 7500,
  ),
  LabeledPhrase('o beto recebeu 2900', _i, amount: 290000),
  LabeledPhrase('ganhei 100 conto de aniversário', _i, amount: 10000),
  LabeledPhrase('chegou o pix de 350 do cliente', _i, amount: 35000),
  LabeledPhrase('o vale recarregou 650', _i, amount: 65000),
  LabeledPhrase(
    'recebi o décimo terceiro, mil e quinhentos',
    _i,
    amount: 150000,
  ),
  LabeledPhrase('me pagaram 120 de um bico', _i, amount: 12000),
  LabeledPhrase('entrou na conta 40 pila de reembolso', _i, amount: 4000),
  LabeledPhrase('salario da ana entrou 3.050', _i, amount: 305000),
];
