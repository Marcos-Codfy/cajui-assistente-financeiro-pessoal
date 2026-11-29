import 'package:design_system/design_system.dart';
import 'package:gallery/src/docs/component_doc.dart';

void _nothing() {}

const _explain = 'Ver a conta';

/// O cartão de número: um número do painel e a frase que diz o que fazer.
final ComponentDoc statCardDoc = ComponentDoc(
  name: 'Cartão de número',
  api: 'CajuiStatCard',
  summary:
      'Um número do painel: o que ele mede, o valor, quanto do todo já foi '
      'usado e uma frase de apoio. O tom é o papel do número, e não um '
      'julgamento: a leitura de bom ou ruim fica com a frase.',
  exampleWidth: 380,
  example: (_) => const CajuiStatCard(
    label: 'Sobra de outubro',
    cents: 42000,
    large: true,
    tone: CajuiAmountTone.positive,
    caption: 'Depois de pagar tudo · 69% da renda já está gasto',
    meter: 0.69,
    glowing: true,
    onPressed: _nothing,
    actionLabel: _explain,
  ),
  useWhen: const [
    'Para os números do mês no Início e no Meu mês: sobra, renda, gastos, vale.',
    'Com onPressed e "Ver a conta" quando o número tem uma conta por trás que a pessoa pode conferir.',
  ],
  avoidWhen: const [
    'Para um valor numa lista: use a linha de lista (CajuiListRow) com o valor (CajuiAmountText) à direita.',
    'Para um assunto sem número principal: use o cartão (CajuiCard).',
    'Para somar dinheiro e vale num cartão só: use dois cartões, o do vale rebaixado.',
  ],
  variants: [
    (
      label: 'Falta, sem brilho',
      api: 'tone: CajuiAmountTone.shortfall',
      builder: (_) => const CajuiStatCard(
        label: 'Faltam para fechar outubro',
        cents: 2375,
        large: true,
        tone: CajuiAmountTone.shortfall,
        caption: r'Faltam R$ 23,75 para fechar. É a meta de corte do mês.',
        meter: 1.07,
      ),
    ),
    (
      label: 'Vale alimentação, rebaixado',
      api: 'sunken: true, tone: CajuiAmountTone.accent',
      builder: (_) => const CajuiStatCard(
        label: 'Vale alimentação do mês',
        cents: 60000,
        tone: CajuiAmountTone.accent,
        caption: 'Cobre o mercado · não se soma ao dinheiro',
        sunken: true,
      ),
    ),
    (
      label: 'De lista, sem destaque',
      api: 'large: false',
      builder: (_) => const CajuiStatCard(
        label: 'Renda do mês',
        cents: 320000,
        caption: 'Em dinheiro: salários e o que mais entrou',
      ),
    ),
  ],
  states: [
    (
      label: 'Sem valor ainda: mostra um travessão',
      api: 'cents: null',
      builder: (_) => const CajuiStatCard(
        label: 'Sobrou ou faltou em outubro',
        large: true,
        caption: 'Cadastre sua renda em Minhas contas para ver se o mês fecha.',
      ),
    ),
    (
      label: 'Tocável, com o convite no pé',
      api: "onPressed: abrir, actionLabel: 'Ver a conta'",
      builder: (_) => const CajuiStatCard(
        label: 'Gastos do mês',
        cents: 278000,
        caption: r'Em dinheiro · o vale cobre mais R$ 600,00',
        onPressed: _nothing,
        actionLabel: _explain,
      ),
    ),
  ],
  props: const [
    (
      name: 'label',
      type: 'String',
      byDefault: null,
      meaning: 'O que o número mede: "Sobra de outubro".',
    ),
    (
      name: 'cents',
      type: 'int?',
      byDefault: null,
      meaning:
          'O valor, em centavos. Nulo quando ainda não dá para calcular, e o '
          'cartão mostra um travessão.',
    ),
    (
      name: 'tone',
      type: 'CajuiAmountTone',
      byDefault: 'neutral',
      meaning: 'O papel do valor: sobra, falta, moeda do vale.',
    ),
    (
      name: 'large',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Se este é o número principal da tela.',
    ),
    (
      name: 'caption',
      type: 'String?',
      byDefault: null,
      meaning: 'A frase de apoio, que diz o que fazer com o número.',
    ),
    (
      name: 'meter',
      type: 'double?',
      byDefault: null,
      meaning:
          'Quanto do todo já foi usado, de 0 a 1 ou mais. Desenha a barra, '
          'que pede caption com o mesmo dado em texto.',
    ),
    (
      name: 'sunken',
      type: 'bool',
      byDefault: 'false',
      meaning: 'Rebaixado: para a moeda que fica ao lado, o vale.',
    ),
    (
      name: 'heroTag',
      type: 'Object?',
      byDefault: null,
      meaning:
          'Faz o valor voar para a tela que mostra o mesmo número com a '
          'mesma etiqueta.',
    ),
    (
      name: 'glowing',
      type: 'bool',
      byDefault: 'false',
      meaning: 'A notícia é boa e o cartão ganha um brilho calmo. Falta nunca brilha.',
    ),
    (
      name: 'celebrate',
      type: 'bool',
      byDefault: 'false',
      meaning:
          'Faz a festa do brilho ao aparecer. Só quando a boa notícia é '
          'nova, senão se repete a cada abertura.',
    ),
    (
      name: 'onPressed',
      type: 'VoidCallback?',
      byDefault: null,
      meaning: 'Abre a conta por trás do número.',
    ),
    (
      name: 'actionLabel',
      type: 'String?',
      byDefault: null,
      meaning: 'O convite ao toque no pé do cartão: "Ver a conta".',
    ),
  ],
  code: '''
CajuiStatCard(
  label: 'Sobra de outubro',
  cents: month.leftoverCents,
  large: true,
  tone: CajuiAmountTone.positive,
  caption: 'Depois de pagar tudo · 69% da renda já está gasto',
  meter: month.spentShare,
  glowing: month.isPositive,
  onPressed: openExplanation,
  actionLabel: 'Ver a conta',
)''',
  accessibility: const [
    'Tocável, o leitor de tela ouve um nome só: o rótulo e o convite, "Sobra de outubro, Ver a conta".',
    'O valor é lido por extenso e uma vez só, mesmo enquanto rola até o número novo.',
    'Sem valor, o travessão é lido como "Ainda sem valor".',
    'Com meter, quem usa escreve a caption com o mesmo dado em texto: é ela que o leitor de tela ouve como valor da barra.',
  ],
  rules: const [
    (
      good: 'Dinheiro e vale em dois cartões, o do vale rebaixado e com "não se soma ao dinheiro".',
      bad: 'Um cartão "Total" que soma o vale alimentação ao dinheiro.',
    ),
    (
      good: r'Falta em silêncio: tom shortfall e a frase "faltam R$ 23,75 para fechar".',
      bad: 'Falta com brilho, exclamação ou palavras como "estourou" e "déficit".',
    ),
  ],
);
