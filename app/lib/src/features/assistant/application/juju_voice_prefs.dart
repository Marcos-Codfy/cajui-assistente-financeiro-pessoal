import 'dart:async';

import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_personas.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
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

  /// Se a pessoa já escolheu a voz nesta abertura do app.
  bool _chosen = false;

  @override
  JujuVoicePrefs build() {
    final saved = ref.read(preferencesStoreProvider).read();
    final offered = ref.read(jujuPersonasProvider);
    if (saved.jujuPersona == null) unawaited(Future.microtask(_adopt));
    return (
      always: saved.jujuSpeaks,
      faster: saved.jujuFaster,
      bargeIn: saved.jujuBargeIn,
      persona: _offered(
        JujuPersona.of(saved.jujuPersona, fallback: offered.first),
      ),
    );
  }

  /// Quem nunca escolheu fica com a padrão, a não ser que já tenha a Dora
  /// baixada: aí continua com ela, para não ficar sem voz até baixar a
  /// outra. A decisão é gravada e não se repete (09/12/2026).
  Future<void> _adopt() async {
    final offered = ref.read(jujuPersonasProvider);
    final voice = ref.read(jujuVoiceProvider)..choose(JujuPersona.dora);
    final dora = await voice.status();
    // A pessoa pode ter escolhido enquanto o aparelho respondia: a escolha
    // dela vence a automática.
    if (!ref.mounted) return;
    if (_chosen) return voice.choose(state.persona);
    final keepDora =
        dora.state == JujuVoiceState.ready &&
        offered.contains(JujuPersona.dora);
    setPersona(keepDora ? JujuPersona.dora : offered.first, quiet: true);
  }

  /// Uma voz que este app não oferece (a Cla na demonstração) vira a padrão.
  JujuPersona _offered(JujuPersona persona) {
    final offered = ref.read(jujuPersonasProvider);
    return offered.contains(persona) ? persona : offered.first;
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
  /// Com [quiet], é a escolha automática do primeiro uso: não cala nada.
  void setPersona(JujuPersona persona, {bool quiet = false}) {
    // O aparelho troca antes de a tela saber: quem ouve a troca pergunta a
    // situação da voz logo em seguida, e tem de ouvir a voz nova (09/12/2026).
    final voice = ref.read(jujuVoiceProvider)..choose(persona);
    state = _with(persona: persona);
    if (!quiet) {
      _chosen = true;
      unawaited(voice.stop());
    }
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
