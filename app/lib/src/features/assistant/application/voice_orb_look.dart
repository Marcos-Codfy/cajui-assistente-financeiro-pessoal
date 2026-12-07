import 'dart:async';

import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O desenho do orbe que a pessoa escolheu (07/12/2026), pelo nome.
///
/// `null` é quem nunca escolheu. Guarda-se o nome, e não o desenho: quem
/// sabe quais desenhos existem e qual é o padrão é o design system, e um
/// nome que deixar de existir volta sozinho ao padrão.
class VoiceOrbLookController extends Notifier<String?> {
  @override
  String? build() => ref.read(preferencesStoreProvider).read().voiceOrbLook;

  /// Escolhe o desenho [name] e guarda a escolha.
  void choose(String name) {
    if (state == name) return;
    state = name;
    unawaited(
      ref
          .read(preferencesStoreProvider)
          .update((saved) => saved.copyWith(voiceOrbLook: name)),
    );
  }
}

/// O desenho do orbe escolhido, pelo nome.
final voiceOrbLookProvider = NotifierProvider<VoiceOrbLookController, String?>(
  VoiceOrbLookController.new,
);
