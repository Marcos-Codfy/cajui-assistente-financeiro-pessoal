import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

const _categories = [
  CajuiVersusBar(
    label: 'Mercado',
    cents: 64000,
    beforeCents: 52000,
    max: 64000,
    note: r'R$ 120,00 a mais que antes',
  ),
  CajuiVersusBar(
    label: 'Transporte',
    cents: 21000,
    beforeCents: 26000,
    max: 64000,
    note: r'R$ 50,00 a menos que antes',
  ),
  CajuiVersusBar(
    label: 'Lazer',
    cents: 9000,
    beforeCents: 0,
    max: 64000,
    note: 'Sem gasto no período anterior',
  ),
];

/// A capa do relatório e as barras comparadas com o mês anterior.
final ComponentDoc reportDoc = ComponentDoc(
  name: 'Relatório',
  api: 'CajuiReportCover, CajuiVersusBar',
  summary:
      'A capa que a Juju entrega na conversa e as barras que comparam cada '
      'categoria com o mês anterior.',
  exampleWidth: 360,
  example: (_) => CajuiReportCover(
    title: 'Relatório de setembro de 2026',
    headline: r'Entraram R$ 312,00 a mais do que saiu',
    bars: const [1, .62, .41, .3, .12],
    actionLabel: 'Abrir o relatório',
    onPressed: () {},
  ),
  useWhen: const [
    'A capa, na conversa: um convite para abrir o relatório inteiro.',
    'As barras, quando a pergunta é "o que mudou?": o risco marca o período anterior.',
  ],
  avoidWhen: const [
    'Para mostrar a evolução de vários meses: use as barras de mês a mês (CajuiBarChart).',
    'Para mostrar a parte de cada um no todo: use o anel (CajuiRingChart).',
  ],
  variants: [
    (
      label: 'Comparação por categoria',
      api: 'CajuiVersusBar',
      builder: (_) =>
          const SizedBox(width: 340, child: Column(children: _categories)),
    ),
  ],
  props: const [
    (
      name: 'headline',
      type: 'String',
      byDefault: null,
      meaning: 'O resultado do mês, em palavras.',
    ),
    (
      name: 'bars',
      type: 'List<double>',
      byDefault: null,
      meaning: 'As maiores despesas, de 0 a 1. São enfeite, e não gráfico.',
    ),
    (
      name: 'cents, beforeCents',
      type: 'int',
      byDefault: null,
      meaning: 'O valor de agora e o de antes. Antes zero não tem risco.',
    ),
    (
      name: 'max',
      type: 'int',
      byDefault: null,
      meaning: 'O maior valor do grupo: todas as barras usam o mesmo.',
    ),
    (
      name: 'note',
      type: 'String',
      byDefault: null,
      meaning: 'A comparação em palavras.',
    ),
  ],
  code: '''
CajuiVersusBar(
  label: change.name,
  cents: change.amount.cents,
  beforeCents: change.before.cents,
  max: largest,
  note: ReportWords.change(change),
)''',
  accessibility: const [
    'A capa é lida pelo título e pelo resultado; as barrinhas são enfeite.',
    'A comparação está sempre escrita: a barra nunca é a única informação.',
    'Com a letra grande, o valor desce para a linha de baixo.',
  ],
  rules: const [
    (
      good: 'Usar o mesmo máximo em todas as barras do grupo.',
      bad: 'Encher cada barra pelo próprio valor, o que faz todas parecerem iguais.',
    ),
  ],
);
