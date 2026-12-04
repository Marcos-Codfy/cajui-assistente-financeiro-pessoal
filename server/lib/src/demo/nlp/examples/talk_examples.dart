/// Frases de treino da rodada 4 para conversa: oi e ajuda, pergunta de
/// conceito e o que a Juju não faz.
///
/// Escritas sem olhar a validação nem o teste, em registros variados
/// (formal, gíria, sem acento, abreviação). Na ajuda e no "não sei", entram
/// palavras que antes só apareciam em outros pedidos ("não", "ajuda"), para
/// nenhuma palavra sozinha decidir o pedido.
const moreHelpExamples = [
  'oi juju, tudo bom?',
  'e aí, blz?',
  'como funciona isso aqui',
  'nao entendi como te usar',
  'me ensina a lançar um gasto',
  'o que eu posso te pedir',
  'vc consegue fazer o que?',
  'boa tarde',
  'não entendi nada desse app, como faz?',
  'primeira vez aqui, como começo?',
  'me dá uma dica de como pedir as coisas',
  'tem tutorial?',
  'oii',
  'olá, pode me ajudar?',
  'como eu registro as coisas com você',
  'quais tipos de pedido vc aceita',
  'bom diaa juju',
  'pode me explicar o que você faz por aqui',
];

/// Pergunta de conceito, sobre como o Cajui conta.
const moreConceptExamples = [
  'o que conta como gasto do mês?',
  'por que o cartão não entra como despesa',
  'pq a fatura não aparece nos gastos',
  'como o app calcula a sobra',
  'o que quer dizer faltam para fechar',
  'o vale é separado do salário?',
  'a renda inclui o vale?',
  'o que é conta fixa',
  'como funciona parcelamento no cajui',
  'compra parcelada conta inteira no mês?',
  'qual a diferença entre conta e gasto',
  'o que acontece quando pago a fatura',
  'os dados ficam salvos onde?',
  'explica a sobra pra mim',
  'pra que serve a categoria outros',
  'o que é amortizar uma dívida',
  'como o cajui trata o pix',
  'gasto previsto é o que?',
  'como ler o resumo do mês',
];

/// O que a Juju não faz: conhecimento geral, conselho, outras tarefas.
const moreUnknownExamples = [
  'me fala uma curiosidade',
  'como faz bolo de cenoura',
  'qual a altura do everest',
  'quem escreveu dom casmurro',
  'devo comprar dólar agora?',
  'qual a melhor ação pra investir',
  'cria uma senha pra mim',
  'manda mensagem pra minha mãe',
  'quanto é 10 dividido por 2',
  'conta até dez',
  'que dia é o carnaval',
  'qual o sentido da vida',
  'canta uma música',
  'me ajuda com o dever de matemática',
  'qual o melhor celular',
];
