import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// A linha estica o texto entre o ponto e o valor; numa largura de celular
/// ela fica como na tela das contas do mês.
Widget _sized(Widget child) => SizedBox(width: 340, child: child);

const List<CajuiTimelineItem> _month = [
  CajuiTimelineItem(
    title: 'Aluguel',
    subtitle: 'dia 5 · pago',
    cents: 145000,
    mark: CajuiTimelineMark.done,
  ),
  CajuiTimelineItem(
    title: 'Internet',
    subtitle: 'venceu dia 8 · a pagar',
    cents: 9990,
    mark: CajuiTimelineMark.late,
  ),
  CajuiTimelineItem(
    title: 'Luz',
    subtitle: 'vence dia 20 · a pagar',
    cents: 18740,
    mark: CajuiTimelineMark.pending,
  ),
  CajuiTimelineItem(
    title: 'Fatura do cartão',
    subtitle: 'vence dia 25 · a pagar',
    cents: 62315,
    mark: CajuiTimelineMark.pending,
  ),
];

DocSpecimen _mark(String label, CajuiTimelineMark mark, String subtitle) => (
  label: label,
  api: 'mark: CajuiTimelineMark.${mark.name}',
  builder: (_) => _sized(
    CajuiTimeline(
      items: [
        CajuiTimelineItem(
          title: 'Água',
          subtitle: subtitle,
          cents: 7420,
          mark: mark,
        ),
      ],
    ),
  ),
);

/// A linha do tempo: as contas do mês na ordem do dia.
final ComponentDoc timelineDoc = ComponentDoc(
  name: 'Linha do tempo',
  api: 'CajuiTimeline',
  summary:
      'Pontos ligados por um traço, de cima para baixo na ordem do dia: o '
      'ponto cheio é o que já foi feito, o vazio o que falta, e o do dia que '
      'passou ganha o tom de falta. Cada item diz o mesmo em palavras.',
  exampleWidth: 360,
  example: (_) => const CajuiTimeline(items: _month),
  useWhen: const [
    'Para as contas do mês em ordem de vencimento, com o que já foi pago.',
    'Para uma sequência com datas em que a ordem importa: parcelas de uma compra.',
  ],
  avoidWhen: const [
    'Para uma lista sem ordem de tempo: use a linha de lista (CajuiListRow).',
    'Para escolher um item e abrir outra tela: a linha do tempo não é tocável; use CajuiListRow com seta.',
  ],
  variants: [
    _mark('Feito', CajuiTimelineMark.done, 'dia 3 · pago'),
    _mark('Por fazer', CajuiTimelineMark.pending, 'vence dia 18 · a pagar'),
    _mark('Dia passou', CajuiTimelineMark.late, 'venceu dia 2 · a pagar'),
  ],
  states: [
    (
      label: 'Mês em andamento',
      api: 'items: [done, late, pending…]',
      builder: (_) => _sized(const CajuiTimeline(items: _month)),
    ),
    (
      label: 'Tudo pago',
      api: 'mark: done',
      builder: (_) => _sized(
        CajuiTimeline(
          items: [
            for (final item in _month)
              CajuiTimelineItem(
                title: item.title,
                subtitle: 'pago',
                cents: item.cents,
                mark: CajuiTimelineMark.done,
              ),
          ],
        ),
      ),
    ),
  ],
  props: const [
    (
      name: 'items',
      type: 'List<CajuiTimelineItem>',
      byDefault: null,
      meaning: 'Os itens, já na ordem, do primeiro ao último.',
    ),
    (
      name: 'CajuiTimelineItem.title',
      type: 'String',
      byDefault: null,
      meaning: 'O que é: "Aluguel".',
    ),
    (
      name: 'CajuiTimelineItem.subtitle',
      type: 'String',
      byDefault: null,
      meaning: 'Quando e como está, em palavras: "vence dia 10 · a pagar".',
    ),
    (
      name: 'CajuiTimelineItem.cents',
      type: 'int',
      byDefault: null,
      meaning: 'O valor, em centavos, à direita.',
    ),
    (
      name: 'CajuiTimelineItem.mark',
      type: 'CajuiTimelineMark',
      byDefault: null,
      meaning: 'done (ponto cheio), pending (vazio) ou late (tom de falta).',
    ),
  ],
  code: '''
CajuiTimeline(
  items: [
    for (final bill in month.bills)
      CajuiTimelineItem(
        title: bill.name,
        subtitle: bill.whenText,
        cents: bill.cents,
        mark: switch (bill.status) {
          BillStatus.paid => CajuiTimelineMark.done,
          BillStatus.overdue => CajuiTimelineMark.late,
          BillStatus.open => CajuiTimelineMark.pending,
        },
      ),
  ],
)''',
  accessibility: const [
    'O ponto é desenho: o leitor de tela lê o título, o subtítulo e o valor de cada item.',
    'Por isso o subtítulo precisa dizer o estado em palavras: "pago", "a pagar", "venceu dia 8".',
    'O dia que passou usa o tom de falta, sem vermelho de alarme.',
  ],
  rules: const [
    (
      good: 'Escreva o estado no subtítulo: "venceu dia 8 · a pagar".',
      bad: 'Deixar só a cor do ponto dizer que a conta atrasou.',
    ),
    (
      good: 'Ordene os itens pela data antes de passar para a linha.',
      bad: 'Misturar datas fora de ordem: o traço sugere sequência.',
    ),
  ],
);
