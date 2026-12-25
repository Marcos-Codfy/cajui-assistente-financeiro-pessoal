import 'exam_case.dart';

const _entry = 'entry.created';
const _cancelled = 'entry.cancelled';
const _card = 'card.defined';
const _debt = 'debt.defined';
const _retired = 'item.retired';

/// Depois do Desfazer no app, ela não conta mais com o que foi desfeito
/// (RN-1178).
const undoCases = <ExamCase>[
  ExamCase(
    'desfeito',
    [
      'cadastra o cartão Arara, fecha dia 3 e vence dia 10',
      'sim',
      ExamCase.undo,
      'quais cartões eu tenho?',
    ],
    anyOf: ['não', 'Não', 'nenhum', 'Nenhum'],
    writes: {_card: 1, _retired: 1},
  ),
  ExamCase(
    'desfeito',
    [
      'cadastra o cartão Arara, fecha dia 3 e vence dia 10',
      'sim',
      ExamCase.undo,
      'o cartão arara tá cadastrado?',
    ],
    anyOf: ['não', 'Não'],
    writes: {_card: 1, _retired: 1},
  ),
  ExamCase(
    'desfeito',
    ['gastei 30 no lanche', ExamCase.undo, 'você lançou o lanche?'],
    anyOf: ['não', 'Não', 'desfe', 'Desfe'],
    writes: {_entry: 1, _cancelled: 1},
  ),
  ExamCase(
    'desfeito',
    ['gastei 30 no lanche', ExamCase.undo, 'gastei 20 no uber'],
    says: [2000],
    never: ['30', 'anche'],
    writes: {_entry: 2, _cancelled: 1},
  ),
  ExamCase(
    'desfeito',
    ['gastei 30 no lanche', ExamCase.undo, 'quanto eu tenho?'],
    says: [185160],
    writes: {_entry: 1, _cancelled: 1},
  ),
  ExamCase(
    'desfeito',
    ['gastei 30 no lanche', ExamCase.undo, 'lança de novo o lanche de 30'],
    tools: {'lancar_despesa'},
    says: [3000],
    writes: {_entry: 2, _cancelled: 1},
  ),
  ExamCase(
    'desfeito',
    [
      'comprei um sofa, devo 10 parcelas de 150 pra Loja Buriti, vence dia 12',
      'sim',
      ExamCase.undo,
      'quais dívidas eu tenho?',
    ],
    anyOf: ['Banco do bairro', 'banco do bairro'],
    never: [r'R$ 150'],
    writes: {_debt: 1, _retired: 1},
  ),
  ExamCase(
    'desfeito',
    [
      'apaga a dívida do banco do bairro',
      'pode apagar',
      ExamCase.undo,
      'ainda devo pro banco do bairro?',
    ],
    anyOf: ['Sim', 'Ainda', 'ainda'],
    never: ['não deve', 'Não'],
    writes: {_retired: 2},
  ),
];
