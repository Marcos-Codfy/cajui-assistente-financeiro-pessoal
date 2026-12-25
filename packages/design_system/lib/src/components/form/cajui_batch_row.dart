import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/motion/cajui_unfold.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Um item de uma lista de cadastros pedidos de uma vez: fechado, diz o nome
/// e se está pronto; aberto, mostra a ficha.
class CajuiBatchRow extends StatelessWidget {
  /// Cria o item [title].
  const new({
    required this.title,
    required this.subtitle,
    required this.isReady,
    required this.isOpen,
    required this.onPressed,
    required this.child,
    super.key,
  });

  /// O nome: "Arara".
  final String title;

  /// O que se sabe, ou o que falta: "falta o vencimento".
  final String subtitle;

  /// Se já dá para confirmar.
  final bool isReady;

  /// Se a ficha está aberta.
  final bool isOpen;

  /// Abre ou fecha a ficha.
  final VoidCallback? onPressed;

  /// A ficha.
  final Widget child;

  static const _radius = BorderRadius.all(CajuiRadius.md);
  static const double _seal = 28;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      CajuiPressable(
        onPressed: onPressed,
        touch: CajuiTouch.card,
        fill: true,
        radius: _radius,
        toggled: isOpen,
        semanticLabel: '$title, $subtitle',
        builder: (context, _) => _header(context),
      ),
      CajuiUnfold(
        child: isOpen
            ? Padding(
                key: const ValueKey('open'),
                padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
                child: child,
              )
            : null,
      ),
    ],
  );

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.sm),
    child: Row(
      spacing: CajuiSpacing.md,
      children: [
        _mark(context),
        Expanded(child: _texts(context)),
        AnimatedRotation(
          turns: isOpen ? 0.25 : 0,
          duration: CajuiDurations.fast,
          child: const CajuiIcon(CajuiIconData.chevronRight, size: 20),
        ),
      ],
    ),
  );

  /// O selo: certo quando está pronto, lápis enquanto falta um dado.
  Widget _mark(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    return AnimatedContainer(
      duration: CajuiDurations.base,
      width: _seal,
      height: _seal,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isReady
            ? colors.intent.positiveSubtle
            : colors.intent.noticeSubtle,
      ),
      child: CajuiIcon(
        isReady ? CajuiIconData.check : CajuiIconData.pencil,
        size: 16,
        color: isReady ? colors.intent.positive : colors.intent.notice,
      ),
    );
  }

  Widget _texts(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.typography.bodyStrong.copyWith(
            color: theme.colors.text.primary,
          ),
        ),
        Text(
          subtitle,
          style: theme.typography.caption.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
      ],
    );
  }
}
