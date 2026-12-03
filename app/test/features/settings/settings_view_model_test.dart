import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_state.dart';
import 'package:cajui/src/features/settings/presentation/settings/settings_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_household_key.dart';
import '../../support/household_book.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;
  late FakeHouseholdKey keys;

  SettingsViewModel settings() =>
      container.read(settingsViewModelProvider.notifier);
  SettingsReady state() =>
      container.read(settingsViewModelProvider) as SettingsReady;

  Future<void> start({
    LedgerUplink? uplink,
    List<LedgerEvent> events = const [],
  }) async {
    keys = FakeHouseholdKey();
    container = ProviderContainer(
      overrides: testOverrides(
        uplink: uplink,
        householdKey: keys,
        journal: MemoryLedgerJournal(events),
      ),
    );
    addTearDown(container.dispose);
    container.listen(settingsViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  test('o app nasce claro, mudo e com vibração', () async {
    await start();

    expect(state().darkTheme, isFalse);
    expect(state().soundEnabled, isFalse);
    expect(state().hapticsEnabled, isTrue);
  });

  test('cada troca vale na hora, sem botão de salvar', () async {
    await start();

    settings()
      ..setDarkTheme(enabled: true)
      ..setSound(enabled: true)
      ..setHaptics(enabled: false);

    expect(state().darkTheme, isTrue);
    expect(state().soundEnabled, isTrue);
    expect(state().hapticsEnabled, isFalse);
  });

  test('ADR-027 · no celular há chave de acesso; na consulta, não', () async {
    await start();
    expect(state().isPhone, isTrue);

    await start(uplink: const NoLedgerUplink());
    expect(state().isPhone, isFalse);
  });

  test('RN-1070 · a linha dos nomes da casa conta os nomes do livro', () async {
    await start(
      events: [
        householdOf(const [testHouseholdName]),
      ],
    );

    expect(state().householdNamesCount, 1);
  });

  test('ADR-027 · "Sair" esquece a entrada deste navegador', () async {
    await start(uplink: const NoLedgerUplink());

    await settings().signOut();

    expect(keys.key, isNull);
  });
}
