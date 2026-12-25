import 'package:design_system/src/components/amount/cajui_amount_text.dart';
import 'package:design_system/src/format/brl_formatter.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/theme/cajui_theme_data.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Um valor comparado com o de antes: a barra é o de agora, e o risco marca
/// onde estava no período anterior.
///
/// Todas as barras de um grupo dividem o mesmo [max], para o tamanho de uma
/// dizer algo sobre a outra. A frase [note] diz a comparação em palavras: a
/// barra e o risco nunca são a única informação (RN-862).
class CajuiVersusBar extends StatelessWidget {
  /// Cria a comparação de [label].
  const new({
    required this.label,
    required this.cents,
    required this.beforeCents,
    required this.max,
    required this.note,
    super.key,
  });

  /// O que se compara: "Mercado".
  final String label;

  /// O valor de agora, em centavos.
  final int cents;

  /// O valor de antes, em centavos. Zero não desenha o risco.
  final int beforeCents;

  /// O maior valor do grupo, em centavos.
  final int max;

  /// A comparação em palavras.
  final String note;

  static const double _height = 12;
  static const double _mark = 3;
  static const _radius = BorderRadius.all(CajuiRadius.pill);

  double _share(int value) => max <= 0 ? 0 : (value / max).clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label, ${BrlFormatter.format(cents)}. $note',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CajuiSpacing.xs,
          children: [
            // Quebra de linha, e não aperto: com a letra grande o valor desce.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: CajuiSpacing.md,
              children: [
                Text(label, style: theme.typography.label),
                CajuiAmountText(cents),
              ],
            ),
            LayoutBuilder(builder: (context, box) => _bar(theme, box.maxWidth)),
            Text(
              note,
              style: theme.typography.caption.copyWith(
                color: theme.colors.text.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(CajuiThemeData theme, double width) {
    final colors = theme.colors;
    return SizedBox(
      height: _height + CajuiSpacing.sm,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Container(
            height: _height,
            decoration: BoxDecoration(
              color: colors.data.track,
              borderRadius: _radius,
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _share(cents)),
            duration: theme.motionLevel.allowsSpring
                ? CajuiDurations.slowest
                : Duration.zero,
            curve: CajuiCurves.enter,
            builder: (_, share, _) => Container(
              height: _height,
              width: width * share,
              decoration: BoxDecoration(
                color: colors.data.variable,
                borderRadius: _radius,
              ),
            ),
          ),
          if (beforeCents > 0)
            Positioned(
              left: (width - _mark) * _share(beforeCents),
              top: 0,
              bottom: 0,
              width: _mark,
              child: ColoredBox(color: colors.text.primary),
            ),
        ],
      ),
    );
  }
}
