import 'dart:async';

import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As escolhas da voz da Juju (BL-135): falar sempre (e não só quando a
/// pergunta foi falada), falar um pouco mais rápido e poder interrompê-la
/// falando por cima (BL-141). A conversa contínua virou a tela de conversa
/// por voz (06/12/2026). E de quem é a voz (BL-144).
typedef JujuVoicePrefs = ({
  bool always,
  bool faster,
  bool bargeIn,
  JujuPersona persona,
});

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
      persona: JujuPersona.of(saved.jujuPersona),
    );
  }

  /// A velocidade da fala, pela escolha.
  double get speed => state.faster ? fasterSpeed : 1;

  /// Liga ou desliga a fala de toda resposta. Desligar cala na hora a fala
  /// que estava tocando.
  void setAlways({required bool enabled}) {
    state = _with(always: enabled);
    if (!enabled) unawaited(ref.read(jujuVoiceProvider).stop());
    _save((p) => p.copyWith(jujuSpeaks: enabled));
  }

  /// Liga ou desliga a voz mais rápida.
  void setFaster({required bool enabled}) {
    state = _with(faster: enabled);
    _save((p) => p.copyWith(jujuFaster: enabled));
  }

  /// Liga ou desliga a interrupção falando por cima (BL-141).
  void setBargeIn({required bool enabled}) {
    state = _with(bargeIn: enabled);
    _save((p) => p.copyWith(jujuBargeIn: enabled));
  }

  /// Troca de quem é a voz. A fala que tocava na voz antiga para: a
  /// próxima resposta já sai na nova.
  void setPersona(JujuPersona persona) {
    state = _with(persona: persona);
    final voice = ref.read(jujuVoiceProvider);
    unawaited(voice.stop());
    voice.choose(persona);
    _save((p) => p.copyWith(jujuPersona: persona.id));
  }

  JujuVoicePrefs _with({
    bool? always,
    bool? faster,
    bool? bargeIn,
    JujuPersona? persona,
  }) => (
    always: always ?? state.always,
    faster: faster ?? state.faster,
    bargeIn: bargeIn ?? state.bargeIn,
    persona: persona ?? state.persona,
  );

  void _save(Preferences Function(Preferences) change) =>
      unawaited(ref.read(preferencesStoreProvider).update(change));
}

/// As escolhas da voz da Juju.
final jujuVoicePrefsProvider =
    NotifierProvider<JujuVoicePrefsController, JujuVoicePrefs>(
      JujuVoicePrefsController.new,
    );
