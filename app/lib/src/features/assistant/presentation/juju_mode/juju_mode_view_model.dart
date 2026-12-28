import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do modo da Juju: mostra o modo em uso e grava a troca.
class JujuModeViewModel extends Notifier<JujuModeState> {
  @override
  JujuModeState build() => JujuModeChoosing(
    current: ref.watch(jujuModeProvider),
    options: JujuMode.values,
  );

  /// A pessoa escolheu [mode].
  void choose(JujuMode mode) =>
      ref.read(jujuModeProvider.notifier).choose(mode);
}

/// O ViewModel do modo da Juju.
final NotifierProvider<JujuModeViewModel, JujuModeState>
jujuModeViewModelProvider = NotifierProvider.autoDispose(JujuModeViewModel.new);
