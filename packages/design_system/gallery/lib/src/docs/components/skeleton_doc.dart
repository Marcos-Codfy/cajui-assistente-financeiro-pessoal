import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// A forma de uma linha de lançamento: o ícone redondo, o nome e a data, e
/// o valor à direita. É o que a lista do mês mostra enquanto carrega.
Widget _entryRow() => const Row(
  spacing: CajuiSpacing.md,
  children: [
    CajuiSkeleton(
      height: 40,
      width: 40,
      radius: BorderRadius.all(CajuiRadius.pill),
    ),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.xs,
        children: [
          CajuiSkeleton.line(width: 140),
          CajuiSkeleton.line(width: 90),
        ],
      ),
    ),
    CajuiSkeleton.line(width: 64),
  ],
);

Widget _list() => Column(
  spacing: CajuiSpacing.lg,
  children: [for (var i = 0; i < 3; i++) _entryRow()],
);

Widget _dots(BuildContext context, {double size = 6}) => CajuiLoadingDots(
  color: CajuiTheme.of(context).colors.text.muted,
  dotSize: size,
);

/// O esqueleto e os pontos: o que a tela mostra enquanto o dado chega.
final ComponentDoc skeletonDoc = ComponentDoc(
  name: 'Esqueleto e carregando',
  api: 'CajuiSkeleton',
  summary:
      'O contorno do conteúdo que ainda está chegando, respirando devagar. '
      'Para a espera curta dentro de um botão ou de uma fala, os três pontos '
      '(CajuiLoadingDots).',
  exampleWidth: 360,
  example: (_) => _list(),
  useWhen: const [
    'Quando uma lista ou um cartão vai aparecer e já se sabe a forma dele.',
    'Os pontos, para a espera dentro de um elemento: a resposta da Juju, o botão salvando.',
  ],
  avoidWhen: const [
    'Quando a área não tem dado nenhum: use o estado vazio (CajuiEmptyState).',
    'Quando o carregamento falhou: use o aviso (CajuiNotice) com "Tentar de novo".',
    'Num botão que está salvando: use loading: true no CajuiButton, que já mostra os pontos.',
  ],
  variants: [
    (
      label: 'Bloco',
      api: 'CajuiSkeleton(height: 72, width: 200)',
      builder: (_) => const CajuiSkeleton(height: 72, width: 200),
    ),
    (
      label: 'Linha de texto',
      api: 'CajuiSkeleton.line(width: 160)',
      builder: (_) => const CajuiSkeleton.line(width: 160),
    ),
    (
      label: 'Redondo',
      api: 'radius: BorderRadius.all(CajuiRadius.pill)',
      builder: (_) => const CajuiSkeleton(
        height: 40,
        width: 40,
        radius: BorderRadius.all(CajuiRadius.pill),
      ),
    ),
    (label: 'Pontos', api: 'CajuiLoadingDots(color: …)', builder: _dots),
    (
      label: 'Pontos maiores',
      api: 'dotSize: 10',
      builder: (context) => _dots(context, size: 10),
    ),
  ],
  states: [
    (
      label: 'Lista do mês carregando',
      api: 'CajuiSkeleton.line',
      builder: (_) => SizedBox(width: 320, child: _list()),
    ),
  ],
  props: const [
    (
      name: 'height',
      type: 'double',
      byDefault: null,
      meaning: 'A altura do bloco. Em .line, fixa em 14.',
    ),
    (
      name: 'width',
      type: 'double?',
      byDefault: null,
      meaning: 'A largura. Sem ela, ocupa o que houver.',
    ),
    (
      name: 'radius',
      type: 'BorderRadius',
      byDefault: 'CajuiRadius.sm (.line: pill)',
      meaning:
          'O canto, para imitar a forma do que vem: cartão, linha, avatar.',
    ),
    (
      name: 'CajuiLoadingDots.color',
      type: 'Color',
      byDefault: null,
      meaning: 'A cor dos pontos, de um token do tema.',
    ),
    (
      name: 'CajuiLoadingDots.dotSize',
      type: 'double',
      byDefault: '6',
      meaning: 'O diâmetro de cada ponto.',
    ),
    (
      name: 'CajuiLoadingDots.semanticLabel',
      type: 'String',
      byDefault: "'Carregando'",
      meaning: 'O que o leitor de tela anuncia enquanto espera.',
    ),
  ],
  code: '''
switch (state) {
  MonthLoading() => Column(
    children: [
      for (var i = 0; i < 3; i++)
        const CajuiSkeleton.line(width: 160),
    ],
  ),
  MonthReady(:final entries) => EntryList(entries),
}''',
  accessibility: const [
    'O esqueleto fica fora da leitura de tela: forma sem conteúdo não tem o que dizer.',
    'Os pontos são região viva e anunciam o rótulo, "Carregando" por padrão.',
    'No movimento reduzido, os dois ficam parados e continuam com o mesmo sentido.',
    'Quem usa precisa dar aos pontos um rótulo do que espera: "Juju está respondendo".',
  ],
  rules: const [
    (
      good: 'Desenhe o esqueleto na forma do conteúdo, para nada pular quando ele chega.',
      bad: 'Um bloco genérico do tamanho da tela, que não lembra o que vem.',
    ),
    (
      good: 'Use os pontos que respiram para a espera do Cajui.',
      bad: 'Um indicador girando no meio da tela.',
    ),
  ],
);
