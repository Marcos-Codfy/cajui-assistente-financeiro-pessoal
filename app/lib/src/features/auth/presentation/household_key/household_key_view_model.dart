import 'package:cajui/src/features/auth/application/household_key_store.dart';
import 'package:cajui/src/features/auth/presentation/household_key/household_key_state.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da tela da chave de acesso (ADR-002, ADR-020).
///
/// Lê a chave guardada neste aparelho, guarda se ela está à mostra e copia
/// sem precisar mostrar. A tela só desenha e devolve os toques.
class HouseholdKeyViewModel extends Notifier<HouseholdKeyState> {
  @override
  HouseholdKeyState build() {
    final key = ref.watch(householdKeyProvider).read();
    return key == null
        ? const HouseholdKeyMissing()
        : HouseholdKeyAvailable(key: key);
  }

  /// "Mostrar" e "Esconder": o mesmo botão alterna.
  void toggleVisibility() {
    final current = state;
    if (current is! HouseholdKeyAvailable) return;
    state = HouseholdKeyAvailable(key: current.key, shown: !current.shown);
  }

  /// Copia a chave para a área de transferência. Devolve se havia o que
  /// copiar, para a tela só confirmar quando copiou de verdade.
  Future<bool> copy() async {
    final current = state;
    if (current is! HouseholdKeyAvailable) return false;
    await Clipboard.setData(ClipboardData(text: current.key));
    return true;
  }
}

/// O ViewModel da chave de acesso. Descartado ao fechar a tela: cada
/// abertura começa com a chave escondida.
final NotifierProvider<HouseholdKeyViewModel, HouseholdKeyState>
householdKeyViewModelProvider = NotifierProvider.autoDispose(
  HouseholdKeyViewModel.new,
);
