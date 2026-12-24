import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// O exemplo vivo: cada parcela paga faz o anel andar.
class _LiveRing extends StatefulWidget {
  const new();

  @override
  State<_LiveRing> createState() => _LiveRingState();
}

class _LiveRingState extends State<_LiveRing> {
  static const _total = 10;
  int _done = 6;

  @override
  Widget build(BuildContext context) => Column(
    spacing: CajuiSpacing.lg,
    children: [
      CajuiProgressRing(
        done: _done,
        total: _total,
        semanticLabel: '$_done de $_total parcelas pagas',
      ),
      CajuiButton(
        label: _done == _total ? 'Começar de novo' : 'Paguei a parcela',
        variant: CajuiButtonVariant.secondary,
        onPressed: () =>
            setState(() => _done = _done == _total ? 0 : _done + 1),
      ),
    ],
  );
}

DocSpecimen _ring(String label, int done, int total) => (
  label: label,
  api: 'done: $done, total: $total',
  builder: (_) => CajuiProgressRing(done: done, total: total, size: 128),
);

/// O anel de progresso: quantas já foram, de um total que se conta.
final ComponentDoc progressRingDoc = ComponentDoc(
  name: 'Anel de progresso',
  api: 'CajuiProgressRing',
  summary:
      'Quantas já foram, de um total que se conta: "6 de 10 parcelas". O anel '
      'avança quando se paga uma e recua quando se desfaz.',
  example: (_) => const _LiveRing(),
  useWhen: const [
    'No detalhe de uma dívida, para as parcelas pagas.',
    'Quando o total é um número pequeno de coisas iguais.',
  ],
  avoidWhen: const [
    'Para dividir um valor em partes: use o anel de fatias (CajuiRingChart).',
    'Numa linha de lista: use o medidor (CajuiMeter), que ocupa menos.',
  ],
  variants: [
    (
      label: 'Com outro texto no meio',
      api: 'center: Text(…)',
      builder: (context) => CajuiProgressRing(
        done: 3,
        total: 4,
        size: 128,
        semanticLabel: '3 de 4 meses',
        center: Text(
          '3 meses',
          style: CajuiTheme.of(context).typography.bodyStrong,
        ),
      ),
    ),
  ],
  states: [
    _ring('Nenhuma ainda', 0, 10),
    _ring('Pela metade', 5, 10),
    _ring('Todas', 10, 10),
    _ring('Total zero: só o trilho', 0, 0),
  ],
  props: const [
    (name: 'done', type: 'int', byDefault: null, meaning: 'Quantas já foram.'),
    (
      name: 'total',
      type: 'int',
      byDefault: null,
      meaning: 'Quantas são ao todo.',
    ),
    (name: 'size', type: 'double', byDefault: '200', meaning: 'O diâmetro.'),
    (
      name: 'center',
      type: 'Widget?',
      byDefault: '"6 de 10"',
      meaning: 'O que vai no meio.',
    ),
    (
      name: 'semanticLabel',
      type: 'String?',
      byDefault: '"6 de 10"',
      meaning: 'A frase do leitor de tela.',
    ),
  ],
  code: r'''
CajuiProgressRing(
  done: debt.paidCount,
  total: debt.totalCount,
  semanticLabel: '${debt.paidCount} de ${debt.totalCount} parcelas pagas',
)''',
  accessibility: const [
    'O leitor de tela ouve a frase inteira, e não o desenho.',
    'O texto do meio encolhe para caber quando a letra do sistema está grande.',
    'No movimento reduzido, o anel já aparece no lugar.',
  ],
  rules: const [
    (
      good: 'Mostre o que já foi pago: 6 de 10.',
      bad: 'Mostrar só o que falta, que faz a dívida parecer parada.',
    ),
  ],
);
