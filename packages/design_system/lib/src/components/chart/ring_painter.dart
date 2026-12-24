import 'dart:math' as math;
import 'dart:ui' show clampDouble, lerpDouble;

import 'package:design_system/src/components/chart/cajui_ring_slice.dart';
import 'package:flutter/widgets.dart';

/// Desenha o anel, no ponto [progress] da troca de uma fatia por outra: a que
/// chega engrossa, a que sai volta, e as demais esmaecem.
class RingPainter extends CustomPainter {
  /// Cria o desenho das [slices].
  const new({
    required this.slices,
    required this.from,
    required this.to,
    required this.progress,
    required this.track,
  });

  /// As fatias, na ordem do anel.
  final List<CajuiRingSlice> slices;

  /// A fatia que estava escolhida.
  final int? from;

  /// A fatia escolhida agora.
  final int? to;

  /// De 0 a 1; pode passar um pouco, pela mola.
  final double progress;

  /// A cor do trilho.
  final Color track;

  static const double _stroke = 22;
  static const double _grow = 9;
  static const double _faded = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate((_stroke + _grow) / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    canvas.drawArc(ring, 0, 2 * math.pi, false, paint..color = track);
    final sum = slices.fold(0, (s, slice) => s + math.max(0, slice.cents));
    if (sum <= 0) return;
    var start = -math.pi / 2;
    for (final (index, slice) in slices.indexed) {
      if (slice.cents <= 0) continue;
      final sweep = slice.cents / sum * 2 * math.pi;
      paint
        ..color = slice.color.withValues(alpha: _alpha(index))
        ..strokeWidth = _stroke + _grow * _between(from == index, to == index);
      // Um fio de folga entre as fatias, para cada uma se ler sozinha. A fatia
      // minúscula guarda um traço visível.
      final arc = math.max(0.015, sweep - 0.04);
      canvas.drawArc(ring, start + (sweep - arc) / 2, arc, false, paint);
      start += sweep;
    }
  }

  double _alpha(int index) {
    final before = from != null && from != index;
    final after = to != null && to != index;
    final faded = clampDouble(_between(before, after), 0, 1);
    return slices[index].color.a * (1 - (1 - _faded) * faded);
  }

  double _between(bool before, bool after) =>
      lerpDouble(before ? 1 : 0, after ? 1 : 0, progress)!;

  @override
  bool shouldRepaint(RingPainter old) =>
      old.slices != slices ||
      old.from != from ||
      old.to != to ||
      old.progress != progress ||
      old.track != track;
}
