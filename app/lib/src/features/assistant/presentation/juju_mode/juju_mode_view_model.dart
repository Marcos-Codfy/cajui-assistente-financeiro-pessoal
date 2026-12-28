import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel da escolha do modelo: mostra o que está em uso na conversa e
/// grava a troca.
class JujuModeViewModel extends Notifier<JujuModeState> {
  /// Cria o ViewModel da conversa [channel].
  new(this.channel);

  /// De qual conversa.
  final JujuChannel channel;

  @override
  JujuModeState build() => JujuModeChoosing(
    current: ref.watch(jujuModeProvider(channel)),
    standard: channel.standard,
    options: JujuMode.values,
  );

  /// A pessoa escolheu [mode].
  void choose(JujuMode mode) =>
      ref.read(jujuModeProvider(channel).notifier).choose(mode);
}

/// O ViewModel da escolha do modelo de cada conversa.
final NotifierProviderFamily<JujuModeViewModel, JujuModeState, JujuChannel>
jujuModeViewModelProvider = NotifierProvider.autoDispose
    .family<JujuModeViewModel, JujuModeState, JujuChannel>(
      JujuModeViewModel.new,
    );
