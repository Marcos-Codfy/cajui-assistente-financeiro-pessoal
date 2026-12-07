import 'dart:ui' as ui;

import 'package:design_system/src/components/voice_orb/voice_orb_motion.dart';
import 'package:design_system/src/tokens/primitives/cajui_dusk_palette.dart';
import 'package:flutter/widgets.dart';

/// Pinta o orbe com o shader do desenho escolhido ou, sem ele, um círculo com
/// gradiente que pulsa com a voz.
///
/// Sem shader é o caso dos testes e de aparelho sem suporte: o orbe perde a
/// cor que escorre, mas a conversa segue com o estado à vista.
final class VoiceOrbPainter extends CustomPainter {
  /// Cria o pintor de [motion], com o [shader] carregado ou `null`.
  new({required this.motion, this.shader}) : super(repaint: motion);

  /// O que muda a cada quadro.
  final VoiceOrbMotion motion;

  /// O shader do orbe, ou `null` para o círculo simples.
  final ui.FragmentShader? shader;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = this.shader;
    if (shader == null) return _plain(canvas, size);
    _uniforms(shader, size);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  /// A ordem é o contrato com os uniforms dos shaders `voice_orb_*.frag`:
  /// é a mesma nos cinco desenhos.
  void _uniforms(ui.FragmentShader shader, Size size) {
    final pointer = motion.pointer ?? const Offset(-9, -9);
    final values = <double>[
      size.width,
      size.height,
      motion.time,
      motion.level,
      motion.listen,
      motion.think,
      motion.speak,
      pointer.dx,
      pointer.dy,
      ..._rgb(CajuiDuskPalette.deep),
      ..._rgb(CajuiDuskPalette.mid),
      ..._rgb(CajuiDuskPalette.gold),
      ..._rgb(CajuiDuskPalette.light),
    ];
    for (final (index, value) in values.indexed) {
      shader.setFloat(index, value);
    }
  }

  static List<double> _rgb(Color color) => [color.r, color.g, color.b];

  void _plain(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (0.28 + 0.04 * motion.level);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        const [
          CajuiDuskPalette.light,
          CajuiDuskPalette.gold,
          CajuiDuskPalette.mid,
        ],
        const [0, 0.45, 1],
      );
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(VoiceOrbPainter oldDelegate) =>
      oldDelegate.shader != shader || oldDelegate.motion != motion;
}
