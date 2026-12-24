import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// "Para onde foi", como no app: uma fatia por grupo do que já saiu em
/// dinheiro, o saldo como a última, e dentro da fatia tocada o que ela tem.
class MonthSpending extends StatefulWidget {
  /// Cria o anel de [sample], com a fatia [selected] aberta.
  const new(this.sample, {this.selected, super.key});

  /// O mês.
  final MonthSample sample;

  /// A fatia já aberta.
  final MonthGroup? selected;

  @override
  State<MonthSpending> createState() => _MonthSpendingState();
}

class _MonthSpendingState extends State<MonthSpending> {
  bool _ofIncome = true;
  late int? _chosen = switch (widget.selected) {
    final group? => _groups.indexOf(group),
    null => null,
  };

  MonthSample get _sample => widget.sample;

  /// Sem nada entrando não há "do que entrou".
  bool get _overIncome => _ofIncome && _sample.income > 0;

  bool get _hasBalance => _overIncome && _sample.result > 0;

  List<MonthGroup> get _groups => [
    for (final group in MonthGroup.values)
      if (_sample.cashOf(group) > 0) group,
  ];

  @override
  Widget build(BuildContext context) {
    if (_groups.isEmpty) return _empty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.lg,
      children: [
        _base(),
        _ring(context),
        _details(context),
        if (_sample.toPay > 0) _missing(),
      ],
    );
  }

  static const Widget _empty = CajuiEmptyState(
    title: 'Nada saiu ainda',
    message:
        'Assim que você marcar uma conta como paga ou lançar um gasto, '
        'aparece aqui para onde foi o dinheiro.',
  );

  Widget _base() => CajuiChipRow<bool>(
    semanticLabel: 'Base da porcentagem',
    options: const [
      (id: true, label: 'Do que entrou'),
      (id: false, label: 'Do que saiu'),
    ],
    selected: _overIncome,
    onSelected: (value) => setState(() {
      _ofIncome = value;
      _chosen = null;
    }),
  );

  Widget _ring(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    final total = _overIncome ? _sample.income : _sample.wentOut;
    return CajuiRingChart(
      slices: [
        for (final group in _groups)
          CajuiRingSlice(
            label: group.slice,
            cents: _sample.cashOf(group),
            color: group.colorIn(colors),
          ),
        if (_hasBalance)
          CajuiRingSlice(
            label: 'Saldo do mês',
            cents: _sample.result,
            color: colors.intent.positive,
          ),
      ],
      total: total,
      shareOf: total,
      centerLabel: _overIncome ? 'Entrou no mês' : 'Saiu no mês',
      selected: _chosen,
      onSelected: (index) => setState(() => _chosen = index),
    );
  }

  /// O que há dentro da fatia escolhida.
  Widget _details(BuildContext context) {
    final chosen = _chosen;
    if (chosen == null) return _hint(context);
    if (chosen >= _groups.length) {
      return const CajuiNotice(
        intent: CajuiNoticeIntent.info,
        what: 'É o que entrou no mês e ainda não saiu.',
      );
    }
    final group = _groups[chosen];
    return CajuiCard(
      sunken: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CajuiSectionTitle(group.slice),
          for (final item in _sample.cashItemsOf(group))
            CajuiListRow(
              title: item.name,
              trailing: CajuiAmountText(item.spent),
              semanticLabel: '${item.name}, ver os lançamentos',
              onPressed: DemoNav.to(context, DemoRoute.entries),
            ),
        ],
      ),
    );
  }

  static Widget _hint(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'Toque em uma fatia para ver o que tem dentro.',
      textAlign: TextAlign.center,
      style: theme.typography.caption.copyWith(color: theme.colors.text.muted),
    );
  }

  /// O que está em aberto e por isso não está no anel.
  Widget _missing() => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: 'Ainda faltam ${BrlFormatter.format(_sample.toPay)} em contas.',
    meaning: 'Elas entram no gráfico quando você marcar que pagou.',
  );
}
