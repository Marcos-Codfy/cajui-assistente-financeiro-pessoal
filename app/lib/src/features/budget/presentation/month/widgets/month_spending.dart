import 'package:cajui/src/core/appearance/flow_look.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// "Para onde foi": o anel só com o que já foi pago, uma fatia por grupo, e o
/// que há dentro da fatia tocada (RN-1160).
class MonthSpending extends StatefulWidget {
  /// Cria o anel de [month].
  const new({required this.month, super.key});

  /// O mês, com as contas já feitas pelo domínio.
  final MonthReady month;

  @override
  State<MonthSpending> createState() => _MonthSpendingState();
}

class _MonthSpendingState extends State<MonthSpending> {
  static const _shown = 6;

  bool _ofIncome = true;
  FlowGroup? _group;
  bool _balance = false;

  MonthFlow get _flow => widget.month.flow;

  /// Sem nada entrando não há "do que entrou".
  bool get _overIncome => _ofIncome && _flow.totalIn.isPositive;

  List<FlowGroup> get _groups => [
    for (final group in FlowGroup.values)
      if (_flow.spentOn(group).isPositive) group,
  ];

  bool get _hasBalance =>
      _overIncome && widget.month.record.leftOver.isPositive;

  @override
  Widget build(BuildContext context) {
    if (_groups.isEmpty && !_hasBalance) return _empty();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.lg,
      children: [
        CajuiChipRow<bool>(
          semanticLabel: 'Base da porcentagem',
          options: const [
            (id: true, label: 'Do que entrou'),
            (id: false, label: 'Do que saiu'),
          ],
          selected: _overIncome,
          onSelected: (value) => setState(() {
            _ofIncome = value;
            _balance = false;
          }),
        ),
        _ring(context),
        _details(context),
        ?_missing(),
      ],
    );
  }

  static Widget _empty() => const CajuiEmptyState(
    title: 'Nada saiu ainda',
    message:
        'Assim que você marcar uma conta como paga ou lançar um gasto, '
        'aparece aqui para onde foi o dinheiro.',
  );

  Widget _ring(BuildContext context) {
    final groups = _groups;
    final total = _overIncome ? _flow.totalIn : _flow.totalOut;
    return CajuiRingChart(
      slices: _slices(CajuiTheme.of(context).colors),
      total: total.cents,
      shareOf: total.cents,
      centerLabel: _overIncome ? 'Entrou no mês' : 'Saiu no mês',
      selected: _balance && _hasBalance
          ? groups.length
          : switch (_group) {
              final group? when groups.contains(group) => groups.indexOf(group),
              _ => null,
            },
      onSelected: (index) => setState(() {
        _balance = index == groups.length;
        _group = index == null || _balance ? null : groups[index];
      }),
    );
  }

  List<CajuiRingSlice> _slices(CajuiColors colors) => [
    for (final group in _groups)
      CajuiRingSlice(
        label: FlowLook.nameOf(group),
        cents: _flow.spentOn(group).cents,
        color: FlowLook.colorOf(group, colors),
      ),
    if (_hasBalance)
      CajuiRingSlice(
        label: 'Saldo do mês',
        cents: widget.month.record.leftOver.cents,
        color: colors.intent.positive,
      ),
  ];

  /// O que há dentro da fatia escolhida.
  Widget _details(BuildContext context) {
    final group = _group;
    if (_balance && _hasBalance) {
      return const CajuiNotice(
        intent: CajuiNoticeIntent.info,
        what: 'É o que entrou no mês e ainda não saiu.',
      );
    }
    if (group == null || !_groups.contains(group)) return _hint(context);
    return _inside(group);
  }

  Widget _inside(FlowGroup group) {
    final parts = _flow.partsOf(group);
    final before = widget.month.previous.spentOn(group);
    return CajuiCard(
      sunken: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CajuiSectionTitle(FlowLook.nameOf(group)),
          for (final part in parts.take(_shown)) _part(part),
          if (parts.length > _shown)
            CajuiDisclosure(
              title: 'Ver mais ${parts.length - _shown}',
              children: [for (final part in parts.skip(_shown)) _part(part)],
            ),
          if (before.isPositive)
            CajuiListRow(
              title: 'No mês passado inteiro',
              trailing: CajuiAmountText(before.cents),
            ),
        ],
      ),
    );
  }

  static Widget _part(FlowPart part) => CajuiListRow(
    title: part.name,
    trailing: CajuiAmountText(part.amount.cents),
  );

  static Widget _hint(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'Toque em uma fatia para ver o que tem dentro.',
      textAlign: TextAlign.center,
      style: theme.typography.caption.copyWith(color: theme.colors.text.muted),
    );
  }

  /// O que está em aberto e por isso não está no anel.
  Widget? _missing() {
    final open = widget.month.money.toPay;
    if (!open.isPositive) return null;
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: 'Ainda faltam ${MoneyFormat.brl(open)} em contas.',
      meaning: 'Elas entram no gráfico quando você marcar que pagou.',
    );
  }
}
