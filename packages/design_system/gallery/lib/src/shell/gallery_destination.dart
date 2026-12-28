import 'package:gallery/src/shell/gallery_group.dart';

/// Cada página da gallery.
///
/// É um enum, e não uma lista, para que o `switch` que monta a página seja
/// exaustivo: acrescentar um destino sem acrescentar a página não compila.
/// A ordem dos valores é a ordem do menu e do "anterior · próxima".
enum GalleryDestination {
  /// O que é o Cajui, o app funcionando e por onde começar.
  overview('Visão geral', GalleryGroup.start, 'visao-geral'),

  /// Como pôr o design system num app e usar tema, tokens e componentes.
  gettingStarted('Como usar', GalleryGroup.start, 'como-usar'),

  /// As regras próprias do Cajui, em pares: o certo e o que evitar.
  doDont('Princípios: faça e evite', GalleryGroup.start, 'faca-e-evite'),

  /// Os papéis de cor, no tema em vigor.
  colors('Cores', GalleryGroup.foundations, 'cores'),

  /// A falta do mês em barro e em vermelho, lado a lado.
  shortfall('Cor da falta', GalleryGroup.foundations, 'cor-da-falta'),

  /// A tabela de contraste, calculada ao vivo.
  contrast('Contraste', GalleryGroup.foundations, 'contraste'),

  /// A escala tipográfica.
  typography('Tipografia', GalleryGroup.foundations, 'tipografia'),

  /// Espaçamento, raio e elevação.
  layout('Espaço, raio e sombra', GalleryGroup.foundations, 'espaco'),

  /// Todos os ícones, percorrendo o enum.
  icons('Ícones', GalleryGroup.foundations, 'icones'),

  /// Curvas, durações, molas e os três níveis de movimento.
  motionDesk('Movimento', GalleryGroup.foundations, 'mesa-de-movimento'),

  /// Os sons, cada um com o seu papel.
  soundDesk('Som', GalleryGroup.foundations, 'mesa-de-som'),

  /// A ação de uma tela, de um cartão ou de um aviso.
  button('Botão', GalleryGroup.components, 'botao'),

  /// O botão só de ícone, com nome embaixo quando cabe.
  iconButton('Botão de ícone', GalleryGroup.components, 'botao-de-icone'),

  /// A escolha de um toque: filtro, atalho, resposta.
  chip('Chip', GalleryGroup.components, 'chip'),

  /// Uma opção entre poucas, com todas à vista.
  chipRow('Escolha em chips', GalleryGroup.components, 'escolha-em-chips'),

  /// O valor em uso, que abre a lista para trocá-lo.
  pickerChip('Seletor em pílula', GalleryGroup.components, 'seletor-em-pilula'),

  /// Liga e desliga uma opção.
  toggle('Interruptor', GalleryGroup.components, 'interruptor'),

  /// As áreas do app, no pé da tela.
  navBar('Barra de navegação', GalleryGroup.components, 'barra-de-navegacao'),

  /// O campo de texto livre.
  textField('Campo de texto', GalleryGroup.components, 'campo-de-texto'),

  /// O campo de dinheiro, em centavos.
  amountField('Campo de valor', GalleryGroup.components, 'campo-de-valor'),

  /// O campo que abre uma lista para escolher.
  selectField('Campo de escolha', GalleryGroup.components, 'campo-de-escolha'),

  /// Um número pequeno, com menos e mais.
  stepper('Contador', GalleryGroup.components, 'contador'),

  /// O valor em reais, no tom do seu papel.
  amountText('Valor em dinheiro', GalleryGroup.components, 'valor-em-dinheiro'),

  /// A superfície que agrupa um assunto.
  card('Cartão', GalleryGroup.components, 'cartao'),

  /// O cartão de crédito em 3D e a escolha da cor, com os bancos primeiro.
  creditCard('Cartão de crédito', GalleryGroup.components, 'cartao-de-credito'),

  /// As iniciais do banco, na cor dele.
  bankMark('Marca do banco', GalleryGroup.components, 'marca-do-banco'),

  /// A porta de entrada em grade, com ícone.
  tile('Ladrilho', GalleryGroup.components, 'ladrilho'),

  /// Um número do mês, com o que ele mede e a conta por trás.
  statCard('Cartão de número', GalleryGroup.components, 'cartao-de-numero'),

  /// Quanto do todo já foi usado.
  meter('Medidor', GalleryGroup.components, 'medidor'),

  /// Quantas já foram, de um total que se conta.
  progressRing(
    'Anel de progresso',
    GalleryGroup.components,
    'anel-de-progresso',
  ),

  /// Uma linha de lista, tocável ou não.
  listRow('Linha de lista', GalleryGroup.components, 'linha-de-lista'),

  /// A linha que se arrasta para cancelar, com desfazer.
  swipeRow('Linha deslizante', GalleryGroup.components, 'linha-deslizante'),

  /// O "Mais" que guarda o que se usa pouco.
  disclosure('Expansível', GalleryGroup.components, 'expansivel'),

  /// O título que separa os blocos de uma tela.
  sectionTitle('Título de seção', GalleryGroup.components, 'titulo-de-secao'),

  /// O quanto a leitura automática acertou.
  confidence(
    'Indicador de confiança',
    GalleryGroup.components,
    'indicador-de-confianca',
  ),

  /// O aviso persistente, com as saídas dentro dele.
  notice('Aviso', GalleryGroup.components, 'aviso'),

  /// O que acabou de acontecer, com "Desfazer" por alguns segundos.
  toast('Aviso com desfazer', GalleryGroup.components, 'aviso-com-desfazer'),

  /// A tela sem conteúdo, que diz por que e o que fazer.
  emptyState('Estado vazio', GalleryGroup.components, 'estado-vazio'),

  /// A forma do que vem, enquanto carrega.
  skeleton('Esqueleto e carregando', GalleryGroup.components, 'esqueleto'),

  /// O esqueleto de toda tela: título, conteúdo e pé.
  screen('Tela', GalleryGroup.components, 'tela'),

  /// A folha que sobe de baixo, para escolher ou confirmar.
  sheet('Folha', GalleryGroup.components, 'folha'),

  /// A fala da Juju e a de quem usa.
  chat('Fala da conversa', GalleryGroup.components, 'fala-da-conversa'),

  /// O que a Juju entendeu, antes de guardar.
  proposalCard(
    'Cartão de confirmação',
    GalleryGroup.components,
    'cartao-de-confirmacao',
  ),

  /// O cadastro que se completa com toques.
  fillForm('Ficha que se completa', GalleryGroup.components, 'ficha'),

  /// Vários cadastros confirmados juntos.
  batchCard('Vários de uma vez', GalleryGroup.components, 'varios-de-uma-vez'),

  /// A capa do relatório e a comparação com o mês anterior.
  report('Relatório', GalleryGroup.components, 'relatorio'),

  /// Barras e anel para o mês e o mês a mês.
  chart('Gráficos', GalleryGroup.components, 'graficos'),

  /// A conta com o botão "Paguei".
  billRow('Conta a pagar', GalleryGroup.components, 'conta-a-pagar'),

  /// Os dias do mês, com o que aconteceu em cada um.
  timeline('Linha do tempo', GalleryGroup.components, 'linha-do-tempo'),

  /// A resposta que chega palavra por palavra.
  streamingText('Texto em fluxo', GalleryGroup.components, 'texto-em-fluxo'),

  /// O vidro sobre a aurora, a esfera de luz e o brilho.
  glass('Vidro e aurora', GalleryGroup.components, 'vidro'),

  /// Os números do mês num carrossel 3D.
  coverFlow('Carrossel 3D', GalleryGroup.components, 'carrossel-3d'),

  /// Os cartões que saem do maço e se empilham ao rolar.
  wallet('Pilha de cartões', GalleryGroup.components, 'pilha-de-cartoes'),

  /// Aviso, vazio, esqueleto, carregando e ícone-herói.
  states(
    'Aviso, vazio e carregando',
    GalleryGroup.patterns,
    'aviso-vazio-e-carregando',
  ),

  /// A ordem dos campos, o botão que diz o que falta e o "confere?".
  forms('Formulários', GalleryGroup.patterns, 'formularios'),

  /// Erro do catálogo: o que houve, o que ficou guardado e a saída.
  errors('Mensagens de erro', GalleryGroup.patterns, 'mensagens-de-erro'),

  /// A fala comum e a fala que pede resposta, com botões ou opções.
  conversation('Conversa', GalleryGroup.patterns, 'conversa'),

  /// Cartão em 3D, número que rola e voa, semente e folha, brilho, mês a
  /// mês e resposta palavra por palavra.
  alive('Microinterações', GalleryGroup.patterns, 'microinteracoes'),

  /// A rolagem que curva nas bordas como a face de um tambor.
  depthScroll('Rolagem em profundidade', GalleryGroup.patterns, 'rolagem-3d'),

  /// O travelling de câmera ao abrir a tela.
  cinematic(
    'Entrada da tela',
    GalleryGroup.patterns,
    'entrada-cinematografica',
  ),

  /// A câmera que avança para a tela nova e orbita entre as abas.
  camera('Troca de tela', GalleryGroup.patterns, 'troca-de-tela'),

  /// Todas as telas do app, em todos os estados, lado a lado.
  screenStates('Estados das telas', GalleryGroup.app, 'estados-das-telas'),

  /// O Painel, em todos os estados.
  home('Painel', GalleryGroup.app, 'inicio'),

  /// A conversa com a Juju, o extrato conferido com ela e as falhas da IA.
  assistant('Juju, a assistente', GalleryGroup.app, 'juju'),

  /// Os lançamentos do mês: a lupa, os atalhos e o já gasto por moeda.
  entries('Lançamentos', GalleryGroup.app, 'lancamentos'),

  /// O novo gasto: os gastos de sempre, o botão que diz o que falta e a
  /// pergunta do valor fora do comum.
  newSpend('Novo gasto', GalleryGroup.app, 'novo-gasto'),

  /// O comprovante que vira lançamento.
  capture('Comprovante', GalleryGroup.app, 'comprovante'),

  /// O saldo real, o que falta pagar e o "Paguei".
  money('Meu dinheiro', GalleryGroup.app, 'meu-dinheiro'),

  /// O relatório, as metas e o que a Juju anotou.
  coach('Acompanhamento', GalleryGroup.app, 'acompanhamento'),

  /// O Meu mês: a renda, cada grupo de contas e o resultado do mês.
  month('Meu mês', GalleryGroup.app, 'meu-mes'),

  /// Os cartões, a fatura e os cadastros do cartão e da parcela.
  statement('Cartões e fatura', GalleryGroup.app, 'fatura'),

  /// As dívidas, na ordem de pagar.
  debts('Minhas dívidas', GalleryGroup.app, 'dividas'),

  /// Os ajustes e a ajuda "Como o Cajui conta".
  settings('Ajustes e ajuda', GalleryGroup.app, 'ajustes'),

  /// Os widgets da tela inicial e o app que nasce deles.
  homeWidget('Widget da tela inicial', GalleryGroup.app, 'widget');

  new(this.title, this.group, this.slug);

  /// O nome da página no menu, igual ao título dela.
  final String title;

  /// O grupo do menu a que a página pertence.
  final GalleryGroup group;

  /// O pedaço do endereço: `/gallery/#/widget`. Curto, sem acento e fixo —
  /// é o que vai no README e no currículo.
  final String slug;

  /// As páginas de um [group], na ordem do menu.
  static Iterable<GalleryDestination> inGroup(GalleryGroup group) =>
      values.where((destination) => destination.group == group);

  /// A página do endereço [slug], se houver.
  static GalleryDestination? bySlug(String slug) {
    for (final destination in values) {
      if (destination.slug == slug) return destination;
    }
    return null;
  }
}
