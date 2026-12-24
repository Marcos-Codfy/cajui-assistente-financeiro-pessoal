import 'exam_case.dart';

const _card = 'card.defined';
const _debt = 'debt.defined';
const _budget = 'budget.defined';
const _retired = 'item.retired';

/// O cadastro pela conversa: ela mostra o que entendeu, e só o "sim" grava
/// (RN-1170).
const registryCases = <ExamCase>[
  ExamCase(
    'cadastro',
    ['cadastra o cartão Arara, fecha dia 3 e vence dia 10'],
    tools: {'cadastrar_cartao'},
    anyOf: ['?'],
  ),
  ExamCase(
    'cadastro',
    ['cadastra o cartao arara fecha dia 3 e vence dia 10', 'pode guardar'],
    writes: {_card: 1},
  ),
  ExamCase('cadastro', [
    'cadastra o cartão Arara, fecha dia 3 e vence dia 10',
    'não, deixa quieto',
  ]),
  ExamCase('cadastro', ['quero cadastrar um cartão novo'], anyOf: ['nome']),
  ExamCase(
    'cadastro',
    [
      'comprei um sofa, devo 10 parcelas de 150 pra Loja Buriti, vence dia 12',
      'sim',
    ],
    writes: {_debt: 1},
  ),
  ExamCase(
    'cadastro',
    ['a parcela do banco do bairro na verdade é 230', 'isso'],
    writes: {_debt: 1},
  ),
  ExamCase(
    'cadastro',
    ['apaga a dívida do banco do bairro', 'pode apagar'],
    writes: {_retired: 1},
  ),
  ExamCase(
    'cadastro',
    ['tira o streaming das contas fixas', 'sim'],
    writes: {_budget: 1},
  ),
  ExamCase(
    'cadastro',
    ['a academia agora é conta fixa, 90 reais todo dia 8', 'sim'],
    writes: {_budget: 1},
  ),
  ExamCase(
    'cadastro',
    ['apaga a dívida do banco do bairro', 'sim', 'opa, desfaz isso'],
    writes: {_retired: 2},
  ),
];
