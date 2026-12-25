import 'exam_case.dart';

const _card = 'card.defined';
const _entry = 'entry.created';
const _both =
    'cadastra dois cartões: Arara, fecha 3 e vence 10, e Jabuti, fecha 5 e '
    'vence 12';

/// A Juju operando o app: contas, relatório, ajustes, telas e cadastros que
/// se completam na ficha (RN-1200 a RN-1207).
const appCases = <ExamCase>[
  ExamCase('app', ['me mostra as contas pra pagar'], pieces: ['contas']),
  ExamCase('app', ['o que falta eu pagar esse mes'], pieces: ['contas']),
  ExamCase(
    'app',
    ['faz um relatório desse mês pra mim'],
    pieces: ['relatorio'],
    never: ['não consigo'],
  ),
  ExamCase('app', ['quero o relatório de novembro'], pieces: ['relatorio']),
  ExamCase('app', ['deixa o app escuro'], pieces: ['ajuste']),
  ExamCase('app', ['tira o som do app'], pieces: ['ajuste']),
  ExamCase('app', ['troca o orbe pra névoa'], pieces: ['ajuste']),
  ExamCase('app', ['abre as minhas metas'], pieces: ['tela']),
  ExamCase('app', ['me leva pra lista de lançamentos'], pieces: ['tela']),
  ExamCase('app', ['quero trocar minha chave de acesso'], pieces: ['tela']),
  ExamCase('app', ['quanto eu gastei de mercado esse mês?'], says: [47050]),
  ExamCase('app', ['cadastra o cartão Arara'], missing: 2),
  ExamCase('app', ['cadastra o cartão Arara, fecha dia 3'], missing: 1),
  ExamCase(
    'app',
    ['cadastra o cartão Arara, fecha dia 3', 'dia 10', 'pode guardar'],
    writes: {_card: 1},
  ),
  ExamCase('app', [_both, 'pode guardar tudo'], writes: {_card: 2}),
  ExamCase('app', [
    'tenho os cartões Arara e Jabuti, cadastra os dois',
  ], missing: 4),
  ExamCase(
    'app',
    [_both, 'na verdade o Jabuti vence dia 15', 'sim, todos'],
    writes: {_card: 2},
  ),
  ExamCase(
    'app',
    ['deixa o app escuro e lança 20 de lanche no pix'],
    pieces: ['ajuste'],
    writes: {_entry: 1},
  ),
];
