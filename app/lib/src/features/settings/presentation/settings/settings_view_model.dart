import 'package:cajui/src/core/appearance/appearance_controller.dart';
import 'package:cajui/src/core/feedback/sound_settings_controller.dart';
import 'package:cajui/src/features/auth/application/household_key_store.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel dos Ajustes (ADR-002).
///
/// Junta as escolhas que moram em lugares diferentes — tema, som, vibração,
/// o tipo de aparelho e os nomes da casa — num estado só, e repassa cada
/// troca a quem a guarda. A tela não conhece nenhum deles.
class SettingsViewModel extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    final sound = ref.watch(soundSettingsProvider);
    final book = ref.watch(ledgerProvider).value;
    return SettingsReady(
      isPhone: ref.watch(ledgerUplinkProvider).isPaired,
      darkTheme: ref.watch(appearanceProvider),
      soundEnabled: sound.soundEnabled,
      hapticsEnabled: sound.hapticsEnabled,
      householdNamesCount: book?.householdNames.names.length ?? 0,
    );
  }

  /// Liga ou desliga o tema escuro.
  void setDarkTheme({required bool enabled}) =>
      ref.read(appearanceProvider.notifier).setDark(enabled: enabled);

  /// Liga ou desliga os sons.
  void setSound({required bool enabled}) =>
      ref.read(soundSettingsProvider.notifier).setSound(enabled: enabled);

  /// Liga ou desliga a vibração.
  void setHaptics({required bool enabled}) =>
      ref.read(soundSettingsProvider.notifier).setHaptics(enabled: enabled);

  /// Esquece a entrada deste navegador. A porta da chave é lida antes de
  /// esperar: quem chama já tirou os Ajustes da tela, e este ViewModel pode
  /// ser descartado no meio do caminho.
  Future<void> signOut() {
    final keys = ref.read(householdKeyProvider);
    return keys.forget();
  }
}

/// O ViewModel dos Ajustes. Descartado ao fechar a tela.
final NotifierProvider<SettingsViewModel, SettingsState>
settingsViewModelProvider = NotifierProvider.autoDispose(SettingsViewModel.new);
