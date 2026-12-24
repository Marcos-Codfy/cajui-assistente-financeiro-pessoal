import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:cajui/src/features/assistant/presentation/juju_voice/juju_voice_page_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Junta o download, as escolhas e o visual da voz para a tela dela.
class JujuVoiceViewModel extends Notifier<JujuVoicePageState> {
  @override
  JujuVoicePageState build() {
    final prefs = ref.watch(jujuVoicePrefsProvider);
    return JujuVoicePageState(
      status: ref.watch(jujuVoiceStatusProvider),
      speaksAlways: prefs.always,
      canInterrupt: prefs.bargeIn,
      orb: ref.watch(voiceOrbStyleProvider),
    );
  }

  /// Baixa a voz escolhida.
  void install() =>
      unawaited(ref.read(jujuVoiceStatusProvider.notifier).install());

  /// Apaga a voz do aparelho.
  void remove() =>
      unawaited(ref.read(jujuVoiceStatusProvider.notifier).remove());

  /// Liga ou desliga a leitura do que foi digitado.
  // O interruptor entrega só o valor.
  // ignore: avoid_positional_boolean_parameters
  void speakAlways(bool on) =>
      ref.read(jujuVoicePrefsProvider.notifier).setAlways(enabled: on);

  /// Liga ou desliga a interrupção por voz.
  // ignore: avoid_positional_boolean_parameters
  void allowInterrupting(bool on) =>
      ref.read(jujuVoicePrefsProvider.notifier).setBargeIn(enabled: on);
}

/// O ViewModel da tela "Voz da Juju".
final NotifierProvider<JujuVoiceViewModel, JujuVoicePageState>
jujuVoicePageProvider = NotifierProvider.autoDispose(JujuVoiceViewModel.new);
