import 'dart:async';

import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Se a Juju lê as respostas em voz alta (BL-135). Nasce desligado e fica
/// guardado nas preferências, como o som.
class JujuSpeaksController extends Notifier<bool> {
  @override
  bool build() => ref.read(preferencesStoreProvider).read().jujuSpeaks;

  /// Liga ou desliga a voz das respostas.
  void set({required bool enabled}) {
    state = enabled;
    // Desligar cala na hora a fala que estava tocando (auditoria de 06/12).
    if (!enabled) unawaited(ref.read(jujuVoiceProvider).stop());
    unawaited(
      ref
          .read(preferencesStoreProvider)
          .update((current) => current.copyWith(jujuSpeaks: enabled)),
    );
  }
}

/// Se a Juju fala as respostas.
final jujuSpeaksProvider = NotifierProvider<JujuSpeaksController, bool>(
  JujuSpeaksController.new,
);
