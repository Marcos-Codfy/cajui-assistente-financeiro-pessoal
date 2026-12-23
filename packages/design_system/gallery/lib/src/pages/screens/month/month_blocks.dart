import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_ring.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';

/// Os blocos do Meu mês, na ordem do app: entrou e saiu, para onde foi, os
/// vencimentos, a renda e o gasto ao lado do previsto.
abstract final class MonthBlocks {
  static String _brl(int cents) => BrlFormatter.format(cents);

  /// A tela inteira do mês [sample].
  static List<Widget> of(MonthSample sample) => [
    _headline(sample),
    if (sample.totalSpent > 0) MonthRing(sample),
    ..._timeline(sample),
    ..._comesIn(sample),
    ..._goesOut(sample),
  ];

  /// A diferença entre o que entrou e o que saiu.
  static Widget _headline(MonthSample sample) {
    final spentMore = sample.result < 0;
    return CajuiStatCard(
      label: spentMore ? 'Saiu a mais do que entrou' : 'Entrou a mais',
      cents: sample.result.abs(),
      tone: spentMore ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      large: true,
      caption:
          'Entrou ${_brl(sample.income)} e saiu ${_brl(sample.wentOut)} em '
          'dinheiro',
    );
  }

  static Widget _row(
    String title,
    int cents, {
    String? subtitle,
    MonthGroup? group,
  }) => CajuiListRow(
    leading: group == null ? null : _Badge(group),
    title: title,
    subtitle: subtitle,
    trailing: CajuiAmountText(cents),
  );

  static List<Widget> _comesIn(MonthSample sample) => [
    const CajuiSectionTitle('Renda do mês'),
    _row('Já recebido', sample.income),
    _row(
      'Vale alimentação',
      sample.voucher,
      subtitle: 'Não é dinheiro: só compra comida',
    ),
  ];

  /// As contas com dia, pagas e a pagar. Sem conta com dia, o bloco some.
  static List<Widget> _timeline(MonthSample sample) => [
    if (sample.bills.isNotEmpty) ...[
      const CajuiSectionTitle('Vencimentos do mês'),
      CajuiTimeline(
        items: [
          for (final bill in sample.bills)
            CajuiTimelineItem(
              title: bill.name,
              subtitle:
                  'vence dia ${bill.day} · '
                  '${bill.paid ? 'paga' : 'a pagar'}',
              cents: bill.cents,
              mark: bill.paid
                  ? CajuiTimelineMark.done
                  : CajuiTimelineMark.pending,
            ),
        ],
      ),
    ],
  ];

  static List<Widget> _goesOut(MonthSample sample) => [
    const CajuiSectionTitle('Gasto e previsto'),
    for (final group in MonthGroup.values) ..._group(sample, group),
    if (sample.tithe > 0)
      _row('Dízimo', sample.tithe, subtitle: 'previsto sobre a renda do mês'),
  ];

  /// O gasto do grupo e, recuada embaixo, cada categoria. O valor à direita
  /// é sempre o gasto; o previsto vem em palavras (RN-1138).
  static List<Widget> _group(MonthSample sample, MonthGroup group) => [
    _row(
      group.title,
      sample.spentOf(group),
      subtitle: 'previsto ${_brl(sample.plannedOf(group))}',
      group: group,
    ),
    for (final item in sample.items[group] ?? const <MonthItem>[])
      Padding(
        padding: const EdgeInsets.only(left: CajuiSpacing.lg),
        child: CajuiListRow(
          title: item.name,
          subtitle: _against(item),
          trailing: CajuiAmountText(item.spent),
        ),
      ),
  ];

  static String _against(MonthItem item) {
    if (item.planned == 0) return 'sem previsto';
    final over = item.spent - item.planned;
    final planned = 'previsto ${_brl(item.planned)}';
    return over > 0
        ? '$planned · passou ${_brl(over)}'
        : '$planned · ainda cabe ${_brl(-over)}';
  }
}

/// O ícone do grupo, na cor dele, no começo da linha.
class _Badge extends StatelessWidget {
  const new(this.group);

  final MonthGroup group;

  @override
  Widget build(BuildContext context) => CajuiIcon(
    group.icon,
    size: 20,
    color: group.colorIn(CajuiTheme.of(context).colors),
  );
}
