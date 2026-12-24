import 'package:design_system/src/components/credit_card/cajui_bank_mark.dart';
import 'package:design_system/src/components/credit_card/cajui_card_skin.dart';
import 'package:design_system/src/components/credit_card/card_skin_look.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Uma cor do seletor: o quadradinho com o gradiente, a marca do banco e o
/// nome embaixo. A escolhida troca a marca pelo visto e ganha o anel.
class CardSkinTile extends StatelessWidget {
  /// Cria o quadradinho de [skin].
  const new({
    required this.skin,
    required this.selected,
    required this.onPressed,
    this.logo,
    super.key,
  });

  /// A cor.
  final CajuiCardSkin skin;

  /// Se é a escolhida.
  final bool selected;

  /// O que acontece ao tocar.
  final VoidCallback onPressed;

  /// O logo do banco, se o app tiver.
  final ImageProvider? logo;

  static const double _side = 52;
  static const double _width = 76;
  static const _radius = BorderRadius.all(CajuiRadius.md);

  @override
  Widget build(BuildContext context) {
    // A coluna alarga com a fonte, até um limite: "Santander" a 200% não cabe
    // na largura de sempre.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return CajuiPressable(
      onPressed: onPressed,
      semanticLabel: skin.label,
      selected: selected,
      radius: _radius,
      builder: (context, _) => SizedBox(
        width: _width * scale,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: CajuiSpacing.xs,
          children: [_swatch(context), _name(context)],
        ),
      ),
    );
  }

  /// O anel fica afastado do quadradinho, com uma folga entre os dois: sobre
  /// a cor de um banco qualquer, encostado, ele poderia sumir.
  Widget _swatch(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    return AnimatedContainer(
      duration: CajuiDurations.fast,
      padding: const EdgeInsets.all(CajuiSpacing.xxs),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(CajuiRadius.lg),
        border: Border.all(
          width: 2,
          color: colors.action.primary.withValues(alpha: selected ? 1 : 0),
        ),
      ),
      child: Container(
        width: _side,
        height: _side,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: _radius,
          gradient: skin.gradientIn(colors),
        ),
        child: _face(context),
      ),
    );
  }

  Widget? _face(BuildContext context) {
    if (selected) {
      final ink = skin.inkIn(CajuiTheme.of(context).colors);
      return CajuiIcon(CajuiIconData.check, color: ink);
    }
    if (!skin.isBank) return null;
    return CajuiBankMark(skin: skin, logo: logo, size: 32);
  }

  Widget _name(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      skin.label,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(
        color: selected ? theme.colors.text.primary : theme.colors.text.muted,
      ),
    );
  }
}
