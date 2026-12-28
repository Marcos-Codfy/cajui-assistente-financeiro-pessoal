import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Uma pílula com o valor em uso, que abre a lista para trocá-lo: o modelo
/// que responde na conversa com a Juju.
///
/// Difere do `CajuiChip`, que é uma das opções: aqui só aparece a escolhida,
/// e a seta para baixo diz que há outras. Serve quando a escolha é rara e o
/// lugar é apertado; num formulário, use o `CajuiSelectField`.
class CajuiPickerChip extends StatelessWidget {
  /// Cria a pílula com o valor [label].
  const new({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });

  /// O valor em uso.
  final String label;

  /// O que se troca e o valor de agora, para o leitor de tela: "Modelo do
  /// chat: Juju Pro. Trocar".
  final String semanticLabel;

  /// Abre a lista. `null` desabilita.
  final VoidCallback? onPressed;

  static const double _height = 32;
  static const double _arrow = 14;
  static const _radius = BorderRadius.all(CajuiRadius.pill);

  @override
  Widget build(BuildContext context) => CajuiPressable(
    onPressed: onPressed,
    radius: _radius,
    semanticLabel: semanticLabel,
    // O dedo tem os 48 de altura; a pílula é mais baixa que isso.
    builder: (context, states) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CajuiSpacing.touchTarget),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: _pill(context, states),
      ),
    ),
  );

  Widget _pill(BuildContext context, Set<WidgetState> states) {
    final colors = CajuiTheme.of(context).colors;
    final ink = states.contains(WidgetState.disabled)
        ? colors.text.disabled
        : colors.text.primary;
    final lifted =
        states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.pressed);
    return AnimatedContainer(
      duration: CajuiDurations.fast,
      // Mínimo, e não altura fixa: a fonte ampliada passa disso.
      constraints: const BoxConstraints(minHeight: _height),
      padding: const EdgeInsets.symmetric(horizontal: CajuiSpacing.md),
      decoration: BoxDecoration(
        color: lifted ? colors.action.secondaryHover : colors.action.secondary,
        borderRadius: _radius,
        border: Border.all(color: colors.border.field),
      ),
      child: _content(context, ink),
    );
  }

  Widget _content(BuildContext context, Color ink) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: CajuiSpacing.xs,
    children: [
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: CajuiTheme.of(context).typography.label.copyWith(color: ink),
        ),
      ),
      CajuiIcon(CajuiIconData.chevronDown, size: _arrow, color: ink),
    ],
  );
}
