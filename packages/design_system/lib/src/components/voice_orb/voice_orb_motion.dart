import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:design_system/src/components/voice_orb/cajui_voice_mood.dart';
import 'package:flutter/foundation.dart';

/// O que muda no orbe a cada quadro: o tempo, a voz suavizada, o peso de
/// cada estado e o ponto do dedo.
///
/// Nada pula: trocar de estado ou de volume aproxima o valor novo aos
/// poucos, numa curva exponencial medida em segundos — e não em quadros —,
/// então o orbe escorre igual a 60 ou a 120 quadros por segundo. O dono
/// achou a primeira versão brusca (06/12/2026): as taxas daqui são lentas
/// de propósito.
final class VoiceOrbMotion extends ChangeNotifier {
  /// O tempo do shader, em segundos.
  double time = 0;

  /// A voz suavizada, de 0 a 1.
  double level = 0;

  /// O peso de "ouvindo", de 0 a 1.
  double listen = 0;

  /// O peso de "pensando", de 0 a 1.
  double think = 0;

  /// O peso de "falando", de 0 a 1.
  double speak = 0;

  /// O dedo, em coordenadas do orbe (-1 a 1), ou `null` sem toque.
  Offset? pointer;

  /// Quão rápido um estado entra, por segundo: uns dois segundos para a
  /// troca assentar.
  static const moodRate = 1.6;

  /// A voz sobe rápido (o orbe acompanha a sílaba) e desce devagar (não
  /// murcha entre uma palavra e outra).
  static const levelRise = 6.0;

  /// Ver [levelRise].
  static const levelFall = 2.5;

  /// Quão rápido a borda segue o dedo, por segundo.
  static const pointerRate = 4.0;

  /// Avança [seconds] segundos rumo ao [mood] com a voz em [targetLevel].
  void advance(
    double seconds, {
    required CajuiVoiceMood mood,
    required double targetLevel,
    required Offset? pointerTarget,
  }) {
    time += seconds;
    final moodStep = _step(moodRate, seconds);
    listen += ((mood == CajuiVoiceMood.listening ? 1 : 0) - listen) * moodStep;
    think += ((mood == CajuiVoiceMood.thinking ? 1 : 0) - think) * moodStep;
    speak += ((mood == CajuiVoiceMood.speaking ? 1 : 0) - speak) * moodStep;
    final target = targetLevel.clamp(0, 1).toDouble();
    final rate = target > level ? levelRise : levelFall;
    level += (target - level) * _step(rate, seconds);
    pointer = _follow(pointerTarget, seconds);
    notifyListeners();
  }

  /// Uma voz imitada, para quando o orbe fala sem receber o volume de
  /// verdade: duas ondas lentas que se cruzam, como frases, sem tremer.
  static double murmur(double time) {
    final wave = 0.5 + 0.5 * math.sin(time * 3.1) * math.sin(time * 1.3 + 1);
    return 0.3 + 0.7 * wave;
  }

  Offset? _follow(Offset? target, double seconds) {
    if (target == null) return null;
    final from = pointer ?? target;
    return from + (target - from) * _step(pointerRate, seconds);
  }

  /// Quanto do caminho até o alvo se anda em [seconds] a [rate] por
  /// segundo.
  static double _step(double rate, double seconds) =>
      1 - math.exp(-rate * seconds);
}
