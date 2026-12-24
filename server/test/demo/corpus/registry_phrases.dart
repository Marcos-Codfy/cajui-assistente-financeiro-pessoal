import 'package:server/src/demo/demo_intent.dart';

import 'labeled_phrase.dart';

typedef _P = LabeledPhrase;

const DemoIntent _new = DemoIntent.registerItem;
const DemoIntent _fix = DemoIntent.correctItem;
const DemoIntent _out = DemoIntent.removeItem;
const DemoIntent _back = DemoIntent.restoreItem;

/// VALIDAÇÃO dos pedidos de cadastro: é olhando para ela que se ajustam as
/// regras e as frases de treino.
const registryValidationSet = <LabeledPhrase>[
  _P('bota aí um cartão Arara que fecha 3 e vence 10', _new),
  _P('juju guarda meu cartão Pitanga, vence dia vinte', _new),
  _P('comprei uma TV no Jabuti em 10 de 120, já paguei 3', _new),
  _P('comprei o notebook em dezoito vezes de 199,90 e já foram 6', _new),
  _P('devo 350 pra minha irmã', _new),
  _P('tenho um financiamento do carro, 48 parcelas de 890', _new),
  _P('cadastra a academia, 89 todo dia 8', _new),
  _P('anota uma conta fixa: diarista 200 dia 30', _new),
  _P('o Ipê agora vence dia 12', _fix),
  _P('limite do jabuti mudou pra 3500', _fix),
  _P('muda o nome do Jabuti para Arara', _fix),
  _P('o aluguel passou para 1280', _fix),
  _P('a parcela da televisão é 130, corrige', _fix),
  _P('o Zeca quita tudo por 600', _fix),
  _P('apaga o Jabuti', _out),
  _P('pode excluir a dívida do Zeca', _out),
  _P('encerra a internet', _out),
  _P('remove essa parcela da televisão', _out),
  _P('quero de volta o cartão que apaguei', _back),
  _P('desfaz o que você fez no cartão Ipê', _back),
  // Vizinhos que não são cadastro.
  _P('gastei 45 no cartão Ipê', DemoIntent.expense),
  _P('comprei um tênis de 250 no Jabuti em 3x', DemoIntent.expense),
  _P('acabei de pagar a internet', DemoIntent.payBill),
  _P('quando vence o cartão?', DemoIntent.dueBills),
  _P('paguei 200 da dívida do Zeca', DemoIntent.debt),
  _P('cancela a compra de 45 no Ipê', DemoIntent.cancel),
];

/// TESTE dos pedidos de cadastro: escrito com outras palavras, para uma
/// medida só, sem ajuste depois dela.
const registryTestSet = <LabeledPhrase>[
  _P('chegou meu cartão Caju, põe ele aí: fechamento 25, vencimento 4', _new),
  _P('cria um cartão pra mim, nome Mandacaru, limite 1800', _new),
  _P('parcelei a máquina de lavar em 15x de 160 no Ipê, tô na 7', _new),
  _P('comprei um colchão no cartão em 6 vezes de 230 e 2 já estão pagas', _new),
  _P('fiz um empréstimo no Banco Pequi, 18 parcelas de 275 dia 20', _new),
  _P('tô devendo 480 pro mecânico', _new),
  _P('registra a dívida da farmácia do bairro, 160 reais', _new),
  _P('inclui o plano de saúde nas contas fixas, 420 dia 10', _new),
  _P('assinei um aplicativo de música, 22 por mês', _new),
  _P('o Jabuti fecha dia 28 agora', _fix),
  _P('subiram o limite do Ipê pra 6 mil', _fix),
  _P('renomeia o Ipê para Buriti', _fix),
  _P('a internet baixou para 79', _fix),
  _P('aluguel reajustou, 1420 agora', _fix),
  _P('a dívida do Araçá é em 30 parcelas, corrige', _fix),
  _P('ajusta a parcela da loja do Zeca para 95', _fix),
  _P('some com o cartão Jabuti', _out),
  _P('delete a dívida do banco', _out),
  _P('cancela a assinatura da internet', _out),
  _P('já saí do apartamento, encerra o aluguel', _out),
  _P('exclua a parcela da televisão', _out),
  _P('restaura a dívida que eu apaguei', _back),
  _P('traz o cartão Jabuti de volta', _back),
  _P('desfaz a correção do aluguel', _back),
  _P('passei 60 no Jabuti', DemoIntent.expense),
  _P('comprei remédio, 35 no cartão', DemoIntent.expense),
  _P('paguei o aluguel hoje', DemoIntent.payBill),
  _P('abati 150 do empréstimo do Araçá', DemoIntent.debt),
  _P('quanto falta da minha dívida?', DemoIntent.numbers),
  _P('apaga o gasto de 60 do Jabuti', DemoIntent.cancel),
];
