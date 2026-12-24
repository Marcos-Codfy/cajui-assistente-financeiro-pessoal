import 'dart:async';

import 'package:flutter/foundation.dart';

/// O botão segurado: espera um pouco, e então repete cada vez mais depressa.
///
/// De 1 a 31 tocando são trinta toques; segurando, uns três segundos. A espera
/// do começo existe para um toque comum nunca virar dois passos.
class StepperHold {
  /// Cria a repetição, que avisa a cada passo.
  new({required this._onStep});

  /// Devolve `false` quando não há mais para onde ir, e a repetição para.
  final bool Function(int by) _onStep;

  Timer? _timer;

  /// Se a repetição já andou desde que o dedo encostou. É o que impede o toque
  /// final, ao soltar, de contar mais um passo.
  bool ran = false;

  static const _wait = Duration(milliseconds: 420);
  static const _slowest = Duration(milliseconds: 170);
  static const _fastest = Duration(milliseconds: 50);

  /// O dedo encostou no botão que anda [by].
  void start(int by) {
    stop();
    ran = false;
    _timer = Timer(_wait, () => _run(by, _slowest));
  }

  void _run(int by, Duration pace) {
    ran = true;
    if (!_onStep(by)) return stop();
    final next = pace * 0.86;
    _timer = Timer(pace, () => _run(by, next < _fastest ? _fastest : next));
  }

  /// O dedo saiu, ou não há mais o que contar.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Se está contando, para o teste conferir que parou.
  @visibleForTesting
  bool get active => _timer != null;
}
