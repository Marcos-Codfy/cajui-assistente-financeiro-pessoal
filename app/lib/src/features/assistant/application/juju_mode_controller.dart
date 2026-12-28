import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O modelo que a pessoa escolheu para uma das conversas (RN-1209). Vai com
/// toda pergunta dela; quem nunca escolheu fica no de fábrica.
class JujuModeController extends Notifier<JujuMode> {
  /// Cria o controle da conversa [channel].
  new(this.channel);

  /// De qual conversa.
  final JujuChannel channel;

  @override
  JujuMode build() =>
      JujuMode.parse(_savedIn(ref.read(preferencesStoreProvider).read())) ??
      channel.standard;

  String? _savedIn(Preferences saved) => switch (channel) {
    JujuChannel.chat => saved.jujuChatMode,
    JujuChannel.voice => saved.jujuVoiceMode,
  };

  /// Escolhe [mode] e guarda a escolha. Vale da próxima pergunta em diante.
  void choose(JujuMode mode) {
    if (state == mode) return;
    state = mode;
    unawaited(
      ref
          .read(preferencesStoreProvider)
          .update(
            (saved) => switch (channel) {
              JujuChannel.chat => saved.copyWith(jujuChatMode: mode.wire),
              JujuChannel.voice => saved.copyWith(jujuVoiceMode: mode.wire),
            },
          ),
    );
  }
}

/// O modelo em uso em cada conversa.
final NotifierProviderFamily<JujuModeController, JujuMode, JujuChannel>
jujuModeProvider =
    NotifierProvider.family<JujuModeController, JujuMode, JujuChannel>(
      JujuModeController.new,
    );
