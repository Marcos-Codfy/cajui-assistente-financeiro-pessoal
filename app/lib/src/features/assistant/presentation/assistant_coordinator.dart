import 'package:cajui/src/core/navigation/navigation_providers.dart';
import 'package:cajui/src/core/navigation/scene_navigator.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_sheet.dart';
import 'package:cajui/src/features/assistant/presentation/juju_voice/juju_voice_page.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_page.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Para onde levam as telas da Juju (ADR-031).
final class AssistantCoordinator {
  /// Cria o coordinator sobre o navegador de cenas.
  const new(this._navigator);

  final SceneNavigator _navigator;

  /// A conversa por voz, em tela cheia (06/12/2026).
  Future<void> openVoiceTalk() => _navigator.push<void>(const VoiceTalkPage());

  /// A escolha do modelo da conversa [channel], por cima dela.
  Future<void> openJujuMode(JujuChannel channel) =>
      _navigator.pushSheet<void>(JujuModeSheet(channel));

  /// O visual do orbe da conversa por voz, aberto de Ajustes (07/12/2026).
  Future<void> openJujuVoice() => _navigator.push<void>(const JujuVoicePage());

  /// O visual do orbe.
  Future<void> openVoiceOrbLook() =>
      _navigator.push<void>(const VoiceOrbLookPage());

  /// Fecha a tela atual.
  void close() => _navigator.pop();
}

/// O coordinator da Juju.
final assistantCoordinatorProvider = Provider<AssistantCoordinator>(
  (ref) => AssistantCoordinator(ref.watch(sceneNavigatorProvider)),
);
