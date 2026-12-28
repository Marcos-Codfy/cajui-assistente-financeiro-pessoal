import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O modo da Juju que a pessoa escolheu (RN-1209). Vai com toda pergunta, e
/// quem nunca escolheu fica no Padrão.
class JujuModeController extends Notifier<JujuMode> {
  @override
  JujuMode build() =>
      JujuMode.parse(ref.read(preferencesStoreProvider).read().jujuMode) ??
      JujuMode.standard;

  /// Escolhe [mode] e guarda a escolha. Vale da próxima pergunta em diante.
  void choose(JujuMode mode) {
    if (state == mode) return;
    state = mode;
    unawaited(
      ref
          .read(preferencesStoreProvider)
          .update((saved) => saved.copyWith(jujuMode: mode.wire)),
    );
  }
}

/// O modo da Juju em uso.
final jujuModeProvider = NotifierProvider<JujuModeController, JujuMode>(
  JujuModeController.new,
);
