/// Frases de treino da rodada 4 para mexer num lançamento: cancelar,
/// corrigir e trocar a categoria.
///
/// A correção ganha frases com e sem "não", e o cancelamento e a troca de
/// categoria também ganham "não", para a palavra deixar de puxar sozinha
/// para a correção.
const moreCancelExamples = [
  'apaga o último gasto que lancei',
  'cancela isso aí',
  'lancei sem querer, desfaz',
  'exclui o lançamento do uber',
  'tira o da farmácia',
  'deleta o último',
  'some com esse lançamento',
  'duplicou o mercado, apaga um',
  'quero cancelar o lançamento de 18,40',
  'desfazer',
  'apaga o ifood de domingo',
  'esse lançamento tá sobrando, remove',
  'cancelar o último registro',
  'exclua por favor o gasto do bar',
  'lancei errado, pode apagar',
  'não quero mais esse lançamento, tira',
  'cancela a compra do posto no crédito',
  'desfaz aquela compra de 80',
];

/// Corrigir valor, data ou forma de pagamento.
const moreCorrectExamples = [
  'o valor tava errado, era 33',
  'na verdade foram 28 reais',
  'muda o valor do uber pra 20',
  'foi 9,50 e não 19,50',
  'a data certa é dia 12',
  'não foi hoje, foi ontem',
  'errei, paguei no crédito',
  'troca pra pix',
  'o mercado foi 52',
  'corrigir o valor para 41',
  'ajusta o último pra 17',
  'foi dezoito reais',
  'o da farmácia foi no dinheiro',
  'era 70 conto, não 90',
  'foi segunda passada',
  'digitei errado, é 26,90',
  'altera o valor do ifood para 60',
  'o certo é 15 reais',
];

/// Trocar a categoria de um lançamento.
const moreRecategorizeExamples = [
  'muda a categoria pra transporte',
  'isso é lazer',
  'coloca na categoria mercado',
  'esse gasto é de saúde',
  'troca pra feira',
  'era restaurante, não lazer',
  'categoria certa é açougue',
  'joga em outros',
  'esse aí vai em hortifruti',
  'põe em assinaturas',
  'o da padaria é mercado',
  'muda pra juros e tarifas',
  'não é mercado, é farmácia',
  'categoria do ifood tá errada, é lanche',
  'altera a categoria para padaria',
  'o bar entra em lazer',
];
