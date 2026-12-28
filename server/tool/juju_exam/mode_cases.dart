import 'exam_case.dart';

/// A escolha do modelo no modo Inteligente (RN-1210): o que é simples fica
/// no Flash, e análise e configuração terminam no Pro. As últimas são escritas de
/// propósito sem as palavras que o servidor procura: ali, quem precisa trocar
/// é a própria Juju.
const modeCases = <ExamCase>[
  ExamCase(
    'modo',
    ['gastei 45 no mercado no pix'],
    engine: 'flash',
    writes: {'entry.created': 1},
  ),
  ExamCase('modo', ['me mostra as contas pra pagar'], engine: 'flash'),
  ExamCase('modo', ['quanto eu gastei de mercado esse mês?'], engine: 'flash'),
  ExamCase('modo', ['deixa o app escuro'], engine: 'pro'),
  ExamCase('modo', ['quais cartões eu tenho?'], engine: 'flash'),
  ExamCase('modo', ['usa o modo pro'], engine: 'pro', pieces: ['ajuste']),
  ExamCase('modo', [
    'cadastra o cartão Arara, limite de 2 mil, fecha dia 3 e vence dia 10',
  ], engine: 'pro'),
  ExamCase('modo', ['como estou esse mês?'], engine: 'pro'),
  ExamCase('modo', ['faz um relatório desse mês'], engine: 'pro'),
  ExamCase('modo', ['posso comprar um tênis de 300?'], engine: 'pro'),
  ExamCase('modo', [
    'como estou esse mês?',
    'e se eu cortar o lanche?',
  ], engine: 'pro'),
  ExamCase('modo', [
    'sobrou um dinheiro, adianto a dívida ou guardo?',
  ], engine: 'pro'),
  ExamCase('modo', [
    'todo mês o dinheiro acaba antes da hora e não sei qual a causa',
  ], engine: 'pro'),
  ExamCase('modo', [
    'qual conta eu deixo pra depois se o salário atrasar?',
  ], engine: 'pro'),
];
