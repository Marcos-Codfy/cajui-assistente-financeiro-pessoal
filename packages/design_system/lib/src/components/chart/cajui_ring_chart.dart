import 'dart:math' as math;

import 'package:design_system/src/components/amount/cajui_amount_text.dart';
import 'package:design_system/src/components/chart/cajui_ring_slice.dart';
import 'package:design_system/src/components/chart/ring_legend_row.dart';
import 'package:design_system/src/components/chart/ring_painter.dart';
import 'package:design_system/src/feedback/cajui_feedback_scope.dart';
import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// O anel de para onde foi o dinheiro: uma fatia por grupo, o total no meio e
/// a legenda embaixo.
///
/// Tocar uma fatia, no anel ou na legenda, faz ela crescer e as outras
/// esmaecerem, e o meio passa a dizer o nome, a parte e o valor dela. Tocar de
/// novo desfaz. Pelo teclado e pelo leitor de tela, a escolha é na legenda.
class CajuiRingChart extends StatefulWidget {
  /// Cria o anel de [slices], com [total] no meio.
  const new({
    required this.slices,
    required this.total,
    required this.centerLabel,
    this.selected,
    this.onSelected,
    this.shareOf,
    super.key,
  });

  /// As fatias, na ordem do anel.
  final List<CajuiRingSlice> slices;

  /// O valor do meio, em centavos, enquanto nenhuma fatia está escolhida.
  final int total;

  /// O que o valor do meio é: "Saiu no mês".
  final String centerLabel;

  /// A fatia escolhida, que se destaca.
  final int? selected;

  /// Avisa a fatia tocada, ou nulo quando se toca de novo a escolhida.
  final ValueChanged<int?>? onSelected;

  /// Do que as porcentagens são parte, em centavos: o que entrou no mês, por
  /// exemplo. Nulo usa a soma das fatias. O desenho divide sempre a soma: um
  /// anel é um inteiro, e não pode passar da volta.
  final int? shareOf;

  @override
  State<CajuiRingChart> createState() => _CajuiRingChartState();
}

class _CajuiRingChartState extends State<CajuiRingChart>
    with SingleTickerProviderStateMixin {
  static const double _size = 208;

  /// O furo do anel: tocar nele não é tocar numa fatia.
  static const double _hole = 58;

  late final AnimationController _change = AnimationController(
    vsync: this,
    duration: CajuiDurations.base,
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _change,
    curve: CajuiCurves.spring,
  );
  int? _from;

  /// A escolhida, se ainda existe: os números mudam com o anel aberto, e a
  /// fatia pode ter zerado.
  int? _valid(CajuiRingChart chart) {
    final index = chart.selected;
    if (index == null || index < 0 || index >= chart.slices.length) return null;
    return chart.slices[index].cents > 0 ? index : null;
  }

  int get _sum =>
      widget.slices.fold(0, (sum, slice) => sum + math.max(0, slice.cents));

  @override
  void didUpdateWidget(CajuiRingChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _valid(oldWidget);
    if (before == _valid(widget)) return;
    _from = before;
    if (motionOf(context) == MotionLevel.reduced) {
      _change.value = 1;
    } else {
      _change.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  void _toggle(int index) =>
      widget.onSelected?.call(index == _valid(widget) ? null : index);

  @override
  Widget build(BuildContext context) {
    final chosen = _valid(widget);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.xs,
      children: [
        Center(child: ExcludeSemantics(child: _ring(context, chosen))),
        const SizedBox(height: CajuiSpacing.sm),
        for (final (index, slice) in widget.slices.indexed)
          if (slice.cents > 0)
            RingLegendRow(
              slice: slice,
              share: _share(slice.cents),
              selected: index == chosen,
              onPressed: widget.onSelected == null
                  ? null
                  : () => _toggle(index),
            ),
      ],
    );
  }

  Widget _ring(BuildContext context, int? chosen) => GestureDetector(
    onTapUp: widget.onSelected == null
        ? null
        : (details) => _hit(details.localPosition),
    child: SizedBox.square(
      dimension: _size,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => CustomPaint(
          painter: RingPainter(
            slices: widget.slices,
            from: _from,
            to: chosen,
            progress: _curve.value,
            track: CajuiTheme.of(context).colors.data.track,
          ),
          child: child,
        ),
        child: Center(child: _center(context, chosen)),
      ),
    ),
  );

  /// O meio troca com uma fusão curta, e encolhe se a fonte grande não couber
  /// no furo.
  Widget _center(BuildContext context, int? chosen) => SizedBox.square(
    dimension: _hole * 2 + CajuiSpacing.lg,
    child: AnimatedSwitcher(
      duration: CajuiDurations.fast,
      child: FittedBox(
        key: ValueKey(chosen),
        fit: BoxFit.scaleDown,
        child: _middle(context, chosen),
      ),
    ),
  );

  Widget _middle(BuildContext context, int? chosen) {
    final theme = CajuiTheme.of(context);
    final slice = chosen == null ? null : widget.slices[chosen];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _hole * 2 + 12),
          child: Text(
            slice?.label ?? widget.centerLabel,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
        ),
        if (slice != null)
          Text(_share(slice.cents), style: theme.typography.amountLarge),
        CajuiAmountText(slice?.cents ?? widget.total),
      ],
    );
  }

  /// A parte, sem casas. O que existe mas arredondaria para zero diz "<1%":
  /// "0%" ao lado de um valor parece erro.
  String _share(int cents) {
    final base = widget.shareOf ?? _sum;
    if (base <= 0) return '0%';
    final share = (cents * 100 / base).round();
    return share == 0 && cents > 0 ? '<1%' : '$share%';
  }

  /// A fatia sob o toque em [at], pelo ângulo a partir do alto. No furo, só
  /// desfaz a escolha.
  void _hit(Offset at) {
    final from = at - const Offset(_size / 2, _size / 2);
    final chosen = _valid(widget);
    if (from.distance < _hole) {
      if (chosen != null) _pick(chosen);
      return;
    }
    final turn = (from.direction + math.pi / 2) % (2 * math.pi);
    var end = 0.0;
    for (final (index, slice) in widget.slices.indexed) {
      if (slice.cents <= 0) continue;
      end += slice.cents / _sum * 2 * math.pi;
      if (turn <= end) return _pick(index);
    }
  }

  void _pick(int index) {
    _toggle(index);
    CajuiFeedbackScope.of(context).cardTapped();
  }
}
