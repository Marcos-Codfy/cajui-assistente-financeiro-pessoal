import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/theme/cajui_theme_data.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// A capa de um relatório: o mês, o número principal e as maiores despesas
/// em barrinhas que sobem quando a capa aparece.
///
/// As barrinhas são um convite, e não um gráfico: os valores e os nomes ficam
/// no relatório, e a leitura de tela diz só o que está escrito.
class CajuiReportCover extends StatelessWidget {
  /// Cria a capa.
  const new({
    required this.title,
    required this.headline,
    required this.bars,
    required this.actionLabel,
    required this.onPressed,
    super.key,
  });

  /// O que é: "Relatório de dezembro".
  final String title;

  /// O número principal, já escrito em palavras.
  final String headline;

  /// As maiores despesas, cada uma de 0 a 1 em relação à maior.
  final List<double> bars;

  /// O convite: "Abrir o relatório".
  final String actionLabel;

  /// Abre o relatório.
  final VoidCallback? onPressed;

  static const _radius = BorderRadius.all(CajuiRadius.xl);
  static const double _plot = 56;
  static const double _least = .08;

  @override
  Widget build(BuildContext context) => CajuiPressable(
    onPressed: onPressed,
    touch: CajuiTouch.card,
    fill: true,
    radius: _radius,
    semanticLabel: '$title. $headline. $actionLabel',
    builder: (context, _) => _page(CajuiTheme.of(context)),
  );

  Widget _page(CajuiThemeData theme) {
    final brand = theme.colors.brand;
    final type = theme.typography;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: brand.auroraSky,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(CajuiSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: CajuiSpacing.sm,
          children: [
            Text(title, style: type.title.copyWith(color: brand.sheen)),
            Text(headline, style: type.label.copyWith(color: brand.sheen)),
            if (bars.isNotEmpty) _bars(theme),
            _invite(theme),
          ],
        ),
      ),
    );
  }

  Widget _bars(CajuiThemeData theme) => SizedBox(
    height: _plot,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: CajuiSpacing.sm,
      children: [
        for (final (index, share) in bars.indexed)
          Expanded(child: _bar(theme, index, share)),
      ],
    ),
  );

  Widget _bar(CajuiThemeData theme, int index, double share) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: share.clamp(_least, 1)),
        duration: theme.motionLevel.allowsSpring
            ? CajuiDurations.slow + CajuiDurations.stagger * index
            : Duration.zero,
        curve: CajuiCurves.settle,
        builder: (_, height, _) => Container(
          height: _plot * height.clamp(0, 1),
          decoration: BoxDecoration(
            color: theme.colors.brand.gold,
            borderRadius: const BorderRadius.vertical(top: CajuiRadius.xs),
          ),
        ),
      );

  Widget _invite(CajuiThemeData theme) {
    final color = theme.colors.brand.sheen;
    return Row(
      spacing: CajuiSpacing.xs,
      children: [
        Flexible(
          child: Text(
            actionLabel,
            style: theme.typography.bodyStrong.copyWith(color: color),
          ),
        ),
        CajuiIcon(CajuiIconData.chevronRight, size: 18, color: color),
      ],
    );
  }
}
