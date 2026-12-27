import 'package:design_system/src/components/form/cajui_fill_field.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// A plaquinha de um dado na ficha: o nome em cima, o valor embaixo. O que
/// falta tem contorno de destaque e diz "Escolher".
class FillFieldTile extends StatelessWidget {
  /// Cria a plaquinha de [field].
  const new({
    required this.field,
    required this.isOpen,
    required this.onPressed,
    super.key,
  });

  /// O dado.
  final CajuiFillField field;

  /// Se é ele que está sendo preenchido agora.
  final bool isOpen;

  /// O toque; nulo só mostra.
  final VoidCallback? onPressed;

  static const _radius = BorderRadius.all(CajuiRadius.md);
  static const _ask = 'Escolher';

  @override
  Widget build(BuildContext context) {
    final press = onPressed;
    if (press == null || !field.canEdit) {
      return MergeSemantics(child: _surface(context));
    }
    return CajuiPressable(
      onPressed: press,
      touch: CajuiTouch.card,
      radius: _radius,
      fill: true,
      selected: isOpen,
      semanticLabel: '${field.label}, ${field.value ?? 'falta preencher'}',
      builder: (context, _) => _surface(context),
    );
  }

  Widget _surface(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    final isMarked = isOpen || field.isMissing;
    return AnimatedContainer(
      duration: CajuiDurations.fast,
      padding: const EdgeInsets.symmetric(
        horizontal: CajuiSpacing.md,
        vertical: CajuiSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isOpen ? colors.surface.high : colors.surface.sunken,
        borderRadius: _radius,
        border: Border.all(
          color: isMarked ? colors.action.primary : colors.border.subtle,
          width: isMarked ? 1.5 : 1,
        ),
      ),
      child: _texts(context),
    );
  }

  Widget _texts(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          field.label,
          style: theme.typography.caption.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
        AnimatedSwitcher(
          duration: CajuiDurations.fast,
          layoutBuilder: (current, leaving) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...leaving, ?current],
          ),
          child: _value(context),
        ),
      ],
    );
  }

  Widget _value(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final style = theme.typography.bodyStrong;
    if (field.value case final value?) {
      return Text(
        value,
        key: ValueKey(value),
        style: style.copyWith(color: theme.colors.text.primary),
      );
    }
    final color = field.isMissing
        ? theme.colors.text.link
        : theme.colors.text.muted;
    return Row(
      key: const ValueKey(_ask),
      mainAxisSize: MainAxisSize.min,
      spacing: CajuiSpacing.xs,
      children: [
        CajuiIcon(CajuiIconData.plus, size: 16, color: color),
        Flexible(
          child: Text(
            field.isMissing ? _ask : 'Se quiser',
            style: style.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
