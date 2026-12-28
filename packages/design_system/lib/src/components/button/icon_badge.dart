import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// O número no canto de um botão de ícone: quantas coisas esperam ali.
///
/// O leitor de tela não o ouve: quem conta é o nome do botão.
class IconBadge extends StatelessWidget {
  /// Cria a marca com [count] sobre [child]; com zero, só [child].
  const new({required this.count, required this.child, super.key});

  /// Quantas coisas esperam.
  final int count;

  /// O botão.
  final Widget child;

  static const double _size = 18;
  static const _max = 9;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Stack(
      children: [
        child,
        Positioned(
          top: CajuiSpacing.xs,
          right: CajuiSpacing.xs,
          child: ExcludeSemantics(child: _mark(context)),
        ),
      ],
    );
  }

  Widget _mark(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colors.action.primary,
        borderRadius: const BorderRadius.all(CajuiRadius.pill),
      ),
      // Num canto de 18 px, o número não cresce com a fonte do aparelho.
      child: Text(
        count > _max ? '$_max+' : '$count',
        textScaler: TextScaler.noScaling,
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.onAction,
        ),
      ),
    );
  }
}
