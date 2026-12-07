import 'dart:async';

import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As escolhas da voz da Juju (BL-135): falar sempre (e não só quando a
/// pergunta foi falada), falar um pouco mais rápido e poder interrompê-la
/// falando por cima (BL-141). A conversa contínua virou a tela de conversa
/// por voz (06/12/2026).
typedef JujuVoicePrefs = ({bool always, bool faster, bool bargeIn});

/// Guarda as escolhas da voz nas preferências, como o som. Todas nascem
/// desligadas: voz inesperada em lugar público constrange.
class JujuVoicePrefsController extends Notifier<JujuVoicePrefs> {
  /// A velocidade de "um pouco mais rápido".
  static const fasterSpeed = 1.15;

  @override
  JujuVoicePrefs build() {
    final saved = ref.read(preferencesStoreProvider).read();
    return (
      always: saved.jujuSpeaks,
      faster: saved.jujuFaster,
      bargeIn: saved.jujuBargeIn,
    );
  }

  /// A velocidade da fala, pela escolha.
  double get speed => state.faster ? fasterSpeed : 1;

  /// Liga ou desliga a fala de toda resposta. Desligar cala na hora a fala
  /// que estava tocando.
  void setAlways({required bool enabled}) {
    state = (always: enabled, faster: state.faster, bargeIn: state.bargeIn);
    if (!enabled) unawaited(ref.read(jujuVoiceProvider).stop());
    _save((p) => p.copyWith(jujuSpeaks: enabled));
  }

  /// Liga ou desliga a voz mais rápida.
  void setFaster({required bool enabled}) {
    state = (always: state.always, faster: enabled, bargeIn: state.bargeIn);
    _save((p) => p.copyWith(jujuFaster: enabled));
  }

  /// Liga ou desliga a interrupção falando por cima (BL-141).
  void setBargeIn({required bool enabled}) {
    state = (always: state.always, faster: state.faster, bargeIn: enabled);
    _save((p) => p.copyWith(jujuBargeIn: enabled));
  }

  void _save(Preferences Function(Preferences) change) =>
      unawaited(ref.read(preferencesStoreProvider).update(change));
}

/// As escolhas da voz da Juju.
final jujuVoicePrefsProvider =
    NotifierProvider<JujuVoicePrefsController, JujuVoicePrefs>(
      JujuVoicePrefsController.new,
    );
