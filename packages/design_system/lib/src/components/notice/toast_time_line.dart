import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:flutter/widgets.dart';

/// O fio que encolhe enquanto o tempo do aviso corre.
///
/// É linear de propósito: aqui a animação é um relógio, e uma curva mentiria
/// sobre quanto falta. No movimento reduzido o fio não aparece, porque parado
/// ele não diria nada.
class ToastTimeLine extends StatelessWidget {
  /// Cria o fio, que some em [duration].
  const new({required this.duration, super.key});

  /// O tempo inteiro.
  final Duration duration;

  static const double _thickness = 3;

  @override
  Widget build(BuildContext context) {
    if (motionOf(context) == MotionLevel.reduced) {
      return const SizedBox(height: _thickness);
    }
    final color = CajuiTheme.of(context).colors.action.primary;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: duration,
        builder: (context, left, child) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(widthFactor: left, child: child),
        ),
        child: SizedBox(
          height: _thickness,
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}
