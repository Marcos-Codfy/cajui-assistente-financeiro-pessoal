import 'package:design_system/src/components/amount/cajui_amount_text.dart';
import 'package:design_system/src/components/chart/cajui_ring_slice.dart';
import 'package:design_system/src/format/brl_formatter.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Uma linha da legenda do anel. É por ela que o teclado e o leitor de tela
/// escolhem a fatia, já que um arco não tem como receber foco.
class RingLegendRow extends StatelessWidget {
  /// Cria a linha de [slice], que é [share] do todo.
  const new({
    required this.slice,
    required this.share,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  /// A fatia.
  final CajuiRingSlice slice;

  /// A parte, já escrita: "31%".
  final String share;

  /// Se é a escolhida.
  final bool selected;

  /// Escolhe ou desfaz a escolha. Nulo deixa a linha só para leitura.
  final VoidCallback? onPressed;

  static const _radius = BorderRadius.all(CajuiRadius.sm);

  String get _spoken => [
    slice.label,
    BrlFormatter.format(slice.cents),
    share,
    ?slice.note,
  ].join(', ');

  @override
  Widget build(BuildContext context) => CajuiPressable(
    onPressed: onPressed,
    selected: selected,
    touch: CajuiTouch.card,
    fill: true,
    radius: _radius,
    semanticLabel: _spoken,
    builder: (context, _) {
      final surface = CajuiTheme.of(context).colors.surface;
      return AnimatedContainer(
        duration: CajuiDurations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: CajuiSpacing.sm,
          vertical: CajuiSpacing.xs,
        ),
        decoration: BoxDecoration(
          borderRadius: _radius,
          color: surface.sunken.withValues(alpha: selected ? 1 : 0),
        ),
        child: Row(
          spacing: CajuiSpacing.md,
          children: [
            _dot(),
            Expanded(child: _texts(context)),
            if (!_large(context)) CajuiAmountText(slice.cents),
          ],
        ),
      );
    },
  );

  /// A bolinha da cor da fatia; a da escolhida, maior.
  Widget _dot() => SizedBox.square(
    dimension: 14,
    child: Center(
      child: AnimatedContainer(
        duration: CajuiDurations.fast,
        width: selected ? 14 : 10,
        height: selected ? 14 : 10,
        decoration: BoxDecoration(color: slice.color, shape: BoxShape.circle),
      ),
    ),
  );

  /// Com a fonte grande o valor desce para baixo do nome: lado a lado, os dois
  /// não cabem num celular estreito.
  static bool _large(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.3;

  Widget _texts(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final note = slice.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${slice.label} · $share', style: theme.typography.body),
        if (_large(context)) CajuiAmountText(slice.cents),
        if (note != null)
          Text(
            note,
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
      ],
    );
  }
}
