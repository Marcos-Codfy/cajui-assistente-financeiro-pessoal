import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/examples/edit_examples.dart';
import 'package:server/src/demo/nlp/examples/money_examples.dart';
import 'package:server/src/demo/nlp/examples/query_examples.dart';
import 'package:server/src/demo/nlp/examples/registry_examples.dart';
import 'package:server/src/demo/nlp/examples/talk_examples.dart';

/// As frases de treino do classificador de pedidos: a parte TREINO do
/// conjunto de avaliação.
///
/// Ficam no código, e não num arquivo de teste, porque o classificador
/// aprende com elas toda vez que a demonstração sobe. As partes de validação
/// e de teste ficam em `server/test/demo/corpus/`, escritas com outras
/// palavras, para medir se ele generaliza em vez de decorar. Todos os valores
/// e nomes são inventados.
///
/// Entram também as sugestões que o próprio app mostra na conversa
/// (`AssistantSuggestions`, no app): são frases que a demonstração recebe
/// com certeza, e não frases da validação ou do teste.
abstract final class IntentExamples {
  /// Frases de exemplo de cada pedido: as da rodada 1 e as da rodada 4.
  static const byIntent = <DemoIntent, List<String>>{
    DemoIntent.help: [..._help, ...moreHelpExamples],
    DemoIntent.concept: [..._concept, ...moreConceptExamples],
    DemoIntent.cancel: [..._cancel, ...moreCancelExamples],
    DemoIntent.correct: [..._correct, ...moreCorrectExamples],
    DemoIntent.recategorize: [..._recategorize, ...moreRecategorizeExamples],
    DemoIntent.income: [..._income, ...moreIncomeExamples],
    DemoIntent.debt: [..._debt, ...moreDebtExamples],
    DemoIntent.expense: [..._expense, ...moreExpenseExamples],
    DemoIntent.payBill: [..._payBill, ...morePayBillExamples],
    DemoIntent.dueBills: [..._dueBills, ...moreDueBillsExamples],
    DemoIntent.list: [..._list, ...moreListExamples],
    DemoIntent.numbers: [..._numbers, ...moreNumbersExamples],
    DemoIntent.registerItem: registerItemExamples,
    DemoIntent.correctItem: correctItemExamples,
    DemoIntent.removeItem: removeItemExamples,
    DemoIntent.restoreItem: restoreItemExamples,
    DemoIntent.unknown: [..._unknown, ...moreUnknownExamples],
  };

  /// Só as frases de antes da rodada 4, para comparar o antes e o depois.
  static const original = <DemoIntent, List<String>>{
    DemoIntent.help: _help,
    DemoIntent.concept: _concept,
    DemoIntent.cancel: _cancel,
    DemoIntent.correct: _correct,
    DemoIntent.recategorize: _recategorize,
    DemoIntent.income: _income,
    DemoIntent.debt: _debt,
    DemoIntent.expense: _expense,
    DemoIntent.payBill: _payBill,
    DemoIntent.dueBills: _dueBills,
    DemoIntent.list: _list,
    DemoIntent.numbers: _numbers,
    // Pedidos que nasceram depois da rodada 4.
    DemoIntent.registerItem: [],
    DemoIntent.correctItem: [],
    DemoIntent.removeItem: [],
    DemoIntent.restoreItem: [],
    DemoIntent.unknown: _unknown,
  };

  static const _help = [
    'oi',
    'olá juju',
    'bom dia',
    'boa noite, tudo bem?',
    'ajuda',
    'o que você faz?',
    'o que você sabe fazer',
    'me ajuda a usar o app',
    'quais comandos você entende',
    'opa, e aí',
    'tem algum exemplo de frase?',
    'como eu falo com você',
  ];

  static const _concept = [
    'o que é a sobra do mês?',
    'como o cajui conta os gastos do mês',
    'qual a diferença entre gastos do mês e já gasto',
    'o vale alimentação soma com o dinheiro?',
    'cartão de crédito conta como despesa?',
    'como funciona a fatura do cartão',
    'o que significa renda do mês',
    'explica o que é faltam para fechar',
    'por que os gastos do mês aparecem cheios no começo',
    'como funciona a sincronização',
    'o que entra na renda',
    'pra que serve o vale',
  ];

  static const _cancel = [
    'cancela o último',
    'apaga esse lançamento',
    'exclui o gasto da padaria',
    'desfaz isso',
    'lancei duas vezes',
    'não era isso, apaga',
    'remove o último gasto',
    'cancela o mercado de ontem',
    'tira esse lançamento',
    'deleta o de 30',
    'esquece esse último',
    'pode desfazer a entrada',
  ];

  static const _correct = [
    'era 15',
    'foi 22,90',
    'na verdade foi ontem',
    'errei, era 40',
    'corrige para 18',
    'foi no débito',
    'o valor certo é 27',
    'opa, foi dia 3',
    'era 12,50 e não 21,50',
    'o de 45 era 54',
    'paguei no pix, não no cartão',
    'troca o valor pra 60',
  ];

  static const _recategorize = [
    'muda para farmácia',
    'era mercado',
    'troca a categoria para lazer',
    'coloca em transporte',
    'isso é padaria',
    'muda o da padaria para mercado',
    'categoria errada, é saúde',
    'joga esse em assinaturas',
    'passa pra restaurante',
    'não é outros, é casa',
    'move pra feira',
    'muda a categoria do último',
  ];

  static const _income = [
    'recebi 3200 de salário',
    'caiu o salário de 2800',
    'entrou 150 de um freela',
    'ganhei 50 da minha tia',
    'depositaram 400 no vale',
    'recebi 600 do vale alimentação',
    'pingou 1200 na conta',
    'o salário da Ana caiu, 3100',
    'recebi um pix de 80',
    'entraram 250 de venda',
    'meu pagamento caiu 2500',
    'ganhei 300 de bônus',
  ];

  static const _debt = [
    'abati 200 do empréstimo',
    'paguei 150 da dívida do banco',
    'amortizei 500 do financiamento',
    'quitei 300 com o tio zé',
    'paguei a parcela do empréstimo de 320',
    'mandei 100 pra abater a dívida',
    'abate 250 do banco do bairro',
    'dei 80 pro tio zé da dívida',
    'paguei 400 do que devo ao banco',
    'abater 120 da dívida',
    'amortiza 90 do empréstimo',
    'paguei 60 da parcela do financiamento',
  ];

  static const _expense = [
    'gastei 12 na padaria',
    'paguei 300 no cartão ipê em 3x',
    'comprei remédio por 35',
    '45 no mercado',
    'uber 18,40',
    'torrei 90 no bar',
    'almoço 32 no débito',
    'lança 25 de gasolina',
    'gastei 60 no açougue ontem',
    'saiu 15 de lanche',
    'comprei um tênis de 250 em 5x',
    'meti 40 no ifood',
    'custou 22 a feira',
    'paguei 9,90 no spotify',
    'Gastei 35 no mercado',
  ];

  static const _payBill = [
    'paguei o aluguel',
    'paguei a conta de luz',
    'já paguei a internet',
    'lança o aluguel como pago',
    'paguei a água',
    'pago o condomínio',
    'quitei a netflix',
    'paguei a conta de luz no pix',
    'acabei de pagar o aluguel',
    'a internet tá paga',
    'paguei a energia ontem',
    'paguei o gás',
    'Paguei Aluguel',
  ];

  static const _dueBills = [
    'o que falta pagar?',
    'quais contas vencem esse mês',
    'tenho conta pendente?',
    'contas a pagar',
    'o que ainda tenho que pagar',
    'tem alguma conta vencida?',
    'quais boletos faltam',
    'me lembra das contas do mês',
    'o que vence essa semana',
    'falta pagar alguma coisa?',
    'contas em aberto',
    'quanto ainda devo de contas',
  ];

  static const _list = [
    'o que gastei este mês?',
    'mostra meus lançamentos',
    'meus gastos',
    'últimos gastos',
    'histórico do mês',
    'lista os lançamentos',
    'quais foram meus gastos',
    'me mostra o extrato do mês',
    'o que eu lancei',
    'ver lançamentos',
    'mostra as compras do mês',
    'o que entrou e saiu',
  ];

  static const _numbers = [
    'quanto sobra este mês?',
    'quanto gastei no mercado?',
    'como está o mês?',
    'qual minha renda',
    'quanto falta para fechar',
    'quanto tenho de vale',
    'resumo do mês',
    'quanto vai de assinatura',
    'quanto pago de contas fixas',
    'qual o saldo',
    'como tô de grana',
    'quanto já gastei esse mês',
    'Quanto sobra neste mês?',
    'Para onde foi o dinheiro deste mês?',
  ];

  static const _unknown = [
    'qual a capital da frança?',
    'me conta uma piada',
    'vai chover amanhã?',
    'quem ganhou o jogo ontem',
    'escreve um poema',
    'devo investir em ações?',
    'qual o melhor banco',
    'traduz isso pro inglês',
    'quanto é 2 mais 2',
    'me recomenda um filme',
    'qual a cotação do dólar',
    'você gosta de música?',
  ];
}
