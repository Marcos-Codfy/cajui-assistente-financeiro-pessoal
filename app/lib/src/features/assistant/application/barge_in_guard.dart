import 'dart:async';

import 'package:cajui/src/features/assistant/application/voice_listener.dart';

/// A escuta por cima da fala da Juju (BL-141): ligada só enquanto ela fala,
/// e só com a escolha ligada em Ajustes.
///
/// Liga quando sai o primeiro som dela, e não quando a resposta chega: o eco
/// mais forte é o começo da fala, e o aquecimento do lado nativo tem de cair
/// nele (revisão de 07/12/2026).
final class BargeInGuard {
  /// Cria a guarda sobre o microfone dado; [_isAllowed] diz se a pessoa
  /// ligou a escolha.
  new(this._listener, {required this._isAllowed});

  final VoiceListener _listener;
  final bool Function() _isAllowed;
  bool _on = false;

  /// Saiu som da voz dela, no volume [level].
  void sounded(double level) {
    if (_on || level <= 0 || !_isAllowed()) return;
    _on = true;
    unawaited(_listener.guard(on: true));
  }

  /// Ela parou de falar.
  void release() {
    if (!_on) return;
    _on = false;
    unawaited(_listener.guard(on: false));
  }
}
