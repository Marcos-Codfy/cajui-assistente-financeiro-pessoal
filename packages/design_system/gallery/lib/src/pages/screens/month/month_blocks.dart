import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_ring.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';

/// Os blocos do Meu mês, na ordem do app: o número do mês, o que entra,
/// para onde foi, os vencimentos, o que sai e se sobrou ou faltou.
abstract final class MonthBlocks {
  static String _brl(int cents) => BrlFormatter.format(cents);

  /// A tela inteira do mês [sample].
  static List<Widget> of(MonthSample sample) => [
    ?_headline(sample),
    ..._comesIn(sample),
    if (sample.totalOut > 0) MonthRing(sample),
    ..._timeline(sample),
    ..._goesOut(sample),
    ..._closes(sample),
  ];

  /// O número que voa do Início: a sobra ou o que falta. Sem renda, não há
  /// número, e nada voa.
  static Widget? _headline(MonthSample sample) {
    if (sample.spentPercent == null) return null;
    return sample.closes
        ? CajuiStatCard(
            label: 'Sobra de outubro',
            cents: sample.result,
            tone: CajuiAmountTone.positive,
            large: true,
          )
        : CajuiStatCard(
            label: 'Faltam para fechar outubro',
            cents: -sample.result,
            tone: CajuiAmountTone.shortfall,
            large: true,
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
    _row(
      'Dinheiro',
      sample.income,
      subtitle: sample.income == 0
          ? 'Entradas do mês'
          : 'Salário e extras · é este que paga as contas',
    ),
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
    const CajuiSectionTitle('O que sai'),
    for (final group in MonthGroup.values.take(3)) ..._group(sample, group),
    _row(
      MonthGroup.debt.title,
      sample.debt,
      subtitle: 'Vêm das dívidas cadastradas',
      group: MonthGroup.debt,
    ),
    if (sample.tithe > 0) _row('Dízimo', sample.tithe),
    _row('Total que sai', sample.totalOut),
  ];

  /// O total do grupo e, recuada embaixo, cada categoria: o previsto, o
  /// gasto e o que conta — o maior dos dois (RN-1005).
  static List<Widget> _group(MonthSample sample, MonthGroup group) => [
    _row(group.title, sample.totalOf(group), group: group),
    for (final item in sample.items[group] ?? const <MonthItem>[])
      Padding(
        padding: const EdgeInsets.only(left: CajuiSpacing.lg),
        child: CajuiListRow(
          title: item.name,
          subtitle:
              'previsto ${_brl(item.planned)} · gasto ${_brl(item.spent)}',
          trailing: CajuiAmountText(MonthSample.counted(item)),
        ),
      ),
  ];

  static List<Widget> _closes(MonthSample sample) {
    final percent = sample.spentPercent;
    return [
      const CajuiSectionTitle('Sobrou ou faltou'),
      _row('O vale paga parte do mercado', sample.voucherCovered),
      _row('Precisa sair do bolso', sample.outOfPocket),
      CajuiListRow(
        title: sample.closes ? 'Sobra' : 'Falta para o mês fechar',
        subtitle: sample.closes
            ? 'É quanto resta depois de pagar tudo'
            : 'É a meta de corte do mês',
        trailing: CajuiAmountText(
          sample.result.abs(),
          tone: sample.closes
              ? CajuiAmountTone.positive
              : CajuiAmountTone.shortfall,
        ),
      ),
      CajuiListRow(
        title: 'Já está gasto',
        subtitle: 'Da sua renda em dinheiro',
        trailing: Text(percent == null ? '—' : '$percent%'),
      ),
    ];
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
