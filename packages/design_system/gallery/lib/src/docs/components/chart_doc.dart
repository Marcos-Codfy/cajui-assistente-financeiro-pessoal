import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// Os gráficos medem a largura que recebem; numa largura de celular, as
/// barras ficam do tamanho que têm no app.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

const List<CajuiChartBar> _months = [
  CajuiChartBar(label: 'jun', title: 'Junho', cents: 31200, note: 'Sobrou'),
  CajuiChartBar(label: 'jul', title: 'Julho', cents: -8450, note: 'Faltou'),
  CajuiChartBar(label: 'ago', title: 'Agosto', cents: 12000, note: 'Sobrou'),
  CajuiChartBar(
    label: 'set',
    title: 'Setembro',
    cents: 0,
    note: 'Fechou no zero',
  ),
  CajuiChartBar(label: 'out', title: 'Outubro', cents: 45780, note: 'Sobrou'),
  CajuiChartBar(label: 'nov', title: 'Novembro', cents: 21030, note: 'Sobrou'),
];

/// As fatias pegam a cor dos tokens de dados do tema, por isso nascem do
/// contexto: a mesma lista vale no claro e no escuro.
List<CajuiRingSlice> _slices(BuildContext context) {
  final data = CajuiTheme.of(context).colors.data;
  return [
    CajuiRingSlice(label: 'Contas fixas', cents: 164730, color: data.fixed),
    CajuiRingSlice(label: 'Do dia a dia', cents: 81230, color: data.variable),
    CajuiRingSlice(label: 'Dívidas', cents: 35000, color: data.debt),
    CajuiRingSlice(label: 'Assinaturas', cents: 6180, color: data.subscription),
  ];
}

Widget _ring(BuildContext context, {int? selected}) => CajuiRingChart(
  slices: _slices(context),
  total: 287140,
  centerLabel: 'Sai no mês',
  selected: selected,
);

/// O anel com escolha de verdade: tocar a fatia ou a legenda destaca a
/// fatia, como na tela do mês.
class _RingDemo extends StatefulWidget {
  const new();

  @override
  State<_RingDemo> createState() => _RingDemoState();
}

class _RingDemoState extends State<_RingDemo> {
  int? _chosen;

  @override
  Widget build(BuildContext context) => CajuiRingChart(
    slices: _slices(context),
    total: 287140,
    centerLabel: 'Sai no mês',
    selected: _chosen,
    onSelected: (index) => setState(() => _chosen = index),
  );
}

/// Os gráficos: mês a mês em barras e para onde foi o dinheiro em anel.
final ComponentDoc chartDoc = ComponentDoc(
  name: 'Gráficos',
  api: 'CajuiBarChart',
  summary:
      'Dois gráficos, cada um para uma pergunta. As barras (CajuiBarChart) '
      'mostram o que sobrou ou faltou mês a mês; o anel (CajuiRingChart) '
      'mostra para onde foi o dinheiro do mês. Os dois trazem o valor também '
      'em texto.',
  exampleWidth: 360,
  example: (_) => const CajuiBarChart(
    bars: _months,
    semanticLabel: 'Mês a mês: o que sobrou ou faltou',
  ),
  useWhen: const [
    'Barras para comparar meses: o que sobrou ou faltou em cada um.',
    'Anel para a parte de cada grupo no total do mês: fixos, dia a dia, dívidas.',
  ],
  avoidWhen: const [
    'Para um número só: use o cartão de número (CajuiStatCard).',
    'Para o progresso de uma meta: use o medidor (CajuiMeter), e não um anel de uma fatia.',
    'Para somar vale alimentação ao dinheiro: o vale é outra moeda e fica em barra separada.',
  ],
  variants: [
    (
      label: 'Barras',
      api: 'CajuiBarChart(bars)',
      builder: (_) => _sized(
        const CajuiBarChart(
          bars: _months,
          semanticLabel: 'Mês a mês: o que sobrou ou faltou',
        ),
      ),
    ),
    (
      label: 'Anel',
      api: 'CajuiRingChart(slices, total)',
      builder: (context) => _sized(_ring(context)),
    ),
  ],
  states: [
    (
      label: 'Barras com um mês escolhido',
      api: 'selected: 1',
      builder: (_) => _sized(
        const CajuiBarChart(
          bars: _months,
          selected: 1,
          semanticLabel: 'Mês a mês: o que sobrou ou faltou',
        ),
      ),
    ),
    (
      label: 'Anel com fatia escolhida',
      api: 'selected: 0',
      builder: (context) => _sized(_ring(context, selected: 0)),
    ),
    (
      label: 'Anel tocável',
      api: 'onSelected',
      builder: (_) => _sized(const _RingDemo()),
    ),
  ],
  props: const [
    (
      name: 'bars',
      type: 'List<CajuiChartBar>',
      byDefault: null,
      meaning:
          'Os meses, do mais antigo ao mais novo. Cada um tem label ("nov"), '
          'title ("Novembro"), cents (negativo quando faltou) e note ("Sobrou").',
    ),
    (
      name: 'semanticLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que o gráfico mostra, para o leitor de tela.',
    ),
    (
      name: 'selected',
      type: 'int?',
      byDefault: 'o mês mais novo',
      meaning: 'O mês em destaque no alto.',
    ),
    (
      name: 'onSelected',
      type: 'ValueChanged<int>?',
      byDefault: null,
      meaning: 'Avisa qual mês foi tocado.',
    ),
    (
      name: 'CajuiRingChart.slices',
      type: 'List<CajuiRingSlice>',
      byDefault: null,
      meaning:
          'As fatias: label, cents e color de colors.data. Zero ou menos não '
          'desenha.',
    ),
    (
      name: 'CajuiRingChart.total',
      type: 'int',
      byDefault: null,
      meaning: 'O valor do meio, em centavos.',
    ),
    (
      name: 'CajuiRingChart.centerLabel',
      type: 'String',
      byDefault: null,
      meaning: 'O que o valor do meio é: "Sai no mês".',
    ),
    (
      name: 'CajuiRingChart.selected',
      type: 'int?',
      byDefault: null,
      meaning: 'A fatia em destaque.',
    ),
    (
      name: 'CajuiRingChart.onSelected',
      type: 'ValueChanged<int>?',
      byDefault: null,
      meaning: 'Avisa a fatia tocada, no anel ou na legenda.',
    ),
  ],
  code: '''
CajuiRingChart(
  slices: [
    for (final group in month.groups)
      CajuiRingSlice(
        label: group.name,
        cents: group.totalCents,
        color: group.colorIn(colors),
      ),
  ],
  total: month.totalOutCents,
  centerLabel: 'Sai no mês',
  selected: chosen,
  onSelected: viewModel.choose,
)''',
  accessibility: const [
    r'Cada barra é um botão com o próprio nome: "Março: sobrou R$ 312,00", e o mês escolhido é anunciado como selecionado.',
    'O anel fica fora da leitura; a legenda embaixo é que se escolhe, com nome, valor e porcentagem.',
    'O sentido vem da palavra (sobrou, faltou), e não da cor: a falta usa o tom neutro.',
    'No movimento reduzido, as barras já nascem na altura certa.',
    'Quem usa precisa escrever o semanticLabel dizendo a pergunta que o gráfico responde.',
  ],
  rules: const [
    (
      good: 'Escreva a nota no tom do guia de voz: "Faltou", "Fechou no zero".',
      bad: 'Usar "Déficit" ou pintar de vermelho o mês que não fechou.',
    ),
    (
      good: 'Pegue a cor de cada fatia dos tokens de dados (colors.data).',
      bad: 'Inventar uma cor à mão para um grupo novo.',
    ),
  ],
);
