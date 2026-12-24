import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// Os gráficos medem a largura que recebem; numa largura de celular, as
/// barras ficam do tamanho que têm no app.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

const List<CajuiChartBar> _months = [
  CajuiChartBar(label: 'jun', title: 'Junho', cents: 31200, note: 'Saldo'),
  CajuiChartBar(
    label: 'jul',
    title: 'Julho',
    cents: -8450,
    note: 'Saldo negativo',
  ),
  CajuiChartBar(label: 'ago', title: 'Agosto', cents: 12000, note: 'Saldo'),
  CajuiChartBar(
    label: 'set',
    title: 'Setembro',
    cents: 0,
    note: 'Fechou no zero',
  ),
  CajuiChartBar(label: 'out', title: 'Outubro', cents: 45780, note: 'Saldo'),
  CajuiChartBar(label: 'nov', title: 'Novembro', cents: 21030, note: 'Saldo'),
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

Widget _ring(BuildContext context, {int? selected, int? shareOf}) =>
    CajuiRingChart(
      slices: _slices(context),
      total: 287140,
      centerLabel: 'Saiu no mês',
      selected: selected,
      shareOf: shareOf,
    );

/// A legenda com uma segunda informação embaixo do nome.
Widget _noted(BuildContext context) => CajuiRingChart(
  slices: [
    for (final slice in _slices(context).take(2))
      CajuiRingSlice(
        label: slice.label,
        cents: slice.cents,
        color: slice.color,
        note: 'no mês passado inteiro: ${BrlFormatter.format(98000)}',
      ),
  ],
  total: 245960,
  centerLabel: 'Saiu no mês',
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
    centerLabel: 'Saiu no mês',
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
      'mostram o saldo de cada mês; o anel (CajuiRingChart) mostra para onde '
      'foi o dinheiro. Tocar uma fatia a destaca, e o meio passa a dizer o '
      'nome, a parte e o valor dela.',
  exampleWidth: 360,
  example: (_) => const CajuiBarChart(
    bars: _months,
    semanticLabel: 'Mês a mês: o saldo de cada um',
  ),
  useWhen: const [
    'Barras para comparar o saldo dos meses.',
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
          semanticLabel: 'Mês a mês: o saldo de cada um',
        ),
      ),
    ),
    (
      label: 'Anel',
      api: 'CajuiRingChart(slices, total)',
      builder: (context) => _sized(_ring(context)),
    ),
    (
      label: 'Anel com a parte do que entrou',
      api: 'shareOf: 420000',
      builder: (context) => _sized(_ring(context, shareOf: 420000)),
    ),
    (
      label: 'Anel com nota na legenda',
      api: 'CajuiRingSlice(note)',
      builder: (context) => _sized(_noted(context)),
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
          semanticLabel: 'Mês a mês: o saldo de cada um',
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
          'title ("Novembro"), cents (negativo quando saiu mais do que entrou) e note ("Saldo").',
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
          'As fatias: label, cents, color de colors.data e, se quiser, note '
          'embaixo do nome. Zero ou menos não desenha.',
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
      meaning: 'O que o valor do meio é: "Saiu no mês".',
    ),
    (
      name: 'CajuiRingChart.selected',
      type: 'int?',
      byDefault: null,
      meaning: 'A fatia em destaque.',
    ),
    (
      name: 'CajuiRingChart.onSelected',
      type: 'ValueChanged<int?>?',
      byDefault: null,
      meaning:
          'Avisa a fatia tocada, no anel ou na legenda. Vem nulo quando se '
          'toca de novo a escolhida.',
    ),
    (
      name: 'CajuiRingChart.shareOf',
      type: 'int?',
      byDefault: 'a soma das fatias',
      meaning: 'Do que as porcentagens são parte: o que entrou, por exemplo.',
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
  centerLabel: 'Saiu no mês',
  selected: chosen,
  onSelected: viewModel.choose,
)''',
  accessibility: const [
    r'Cada barra é um botão com o próprio nome: "Março: saldo R$ 312,00", e o mês escolhido é anunciado como selecionado.',
    'O anel fica fora da leitura; pelo teclado e pelo leitor de tela, a escolha é na legenda, com nome, valor e porcentagem.',
    'O sentido vem da palavra (saldo, saldo negativo), e não da cor.',
    'No movimento reduzido, as barras já nascem na altura certa, e a fatia troca sem crescer.',
    'Quem usa precisa escrever o semanticLabel dizendo a pergunta que o gráfico responde.',
  ],
  rules: const [
    (
      good: 'Escreva a nota no tom do guia de voz: "Saldo negativo", "Fechou no zero".',
      bad: 'Usar "Déficit" ou pintar de vermelho o mês que não fechou.',
    ),
    (
      good: 'Pegue a cor de cada fatia dos tokens de dados (colors.data).',
      bad: 'Inventar uma cor à mão para um grupo novo.',
    ),
  ],
);
