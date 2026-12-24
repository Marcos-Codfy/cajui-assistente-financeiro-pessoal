import 'dart:math' as math;

import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Quanto já foi, de um total que se conta: "6 de 10" parcelas pagas.
///
/// O anel cresce quando o número avança, e recua quando se desfaz. Um total
/// zero desenha só o trilho — não há o que dividir —, e um número fora da
/// faixa é trazido para dentro dela.
class CajuiProgressRing extends StatelessWidget {
  /// Cria o anel de [done] em [total].
  const new({
    required this.done,
    required this.total,
    this.size = 200,
    this.center,
    this.semanticLabel,
    super.key,
  });

  /// Quantas já foram.
  final int done;

  /// Quantas são ao todo.
  final int total;

  /// O diâmetro do anel.
  final double size;

  /// O que vai no meio, no lugar do "6 de 10".
  final Widget? center;

  /// O que o leitor de tela diz: "6 de 10 parcelas pagas". Sem isso, ouve só
  /// os dois números.
  final String? semanticLabel;

  int get _total => math.max(0, total);
  int get _done => done.clamp(0, _total);

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel ?? '$_done de $_total',
    excludeSemantics: true,
    child: SizedBox.square(dimension: size, child: _ring(context)),
  );

  Widget _ring(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    final reduced = motionOf(context) == MotionLevel.reduced;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: _total == 0 ? 0 : _done / _total),
      duration: reduced ? Duration.zero : CajuiDurations.slowest,
      curve: CajuiCurves.enter,
      builder: (context, share, child) => CustomPaint(
        painter: _ProgressPainter(
          share: share,
          color: colors.intent.positive,
          track: colors.data.track,
        ),
        child: child,
      ),
      child: _middle(context),
    );
  }

  /// O miolo encolhe para caber no furo do anel: com a fonte grande, sairia
  /// por cima do traço.
  Widget _middle(BuildContext context) => Padding(
    padding: EdgeInsets.all(
      size * _ProgressPainter.thickness + CajuiSpacing.sm,
    ),
    child: Center(
      child: FittedBox(fit: BoxFit.scaleDown, child: center ?? _count(context)),
    ),
  );

  Widget _count(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      '$_done de $_total',
      style: theme.typography.amountLarge.copyWith(
        color: theme.colors.text.primary,
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  const new({required this.share, required this.color, required this.track});

  final double share;
  final Color color;
  final Color track;

  /// A espessura do traço, em parte do diâmetro.
  static const double thickness = 0.1;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * thickness;
    final ring = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(ring, 0, 2 * math.pi, false, paint..color = track);
    if (share <= 0) return;
    canvas.drawArc(
      ring,
      -math.pi / 2,
      share * 2 * math.pi,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.share != share || old.color != color || old.track != track;
}
