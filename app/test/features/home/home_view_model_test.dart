import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/home/application/setup_steps.dart';
import 'package:cajui/src/features/home/presentation/home/home_state.dart';
import 'package:cajui/src/features/home/presentation/home/home_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

/// As preferências em memória: o que se grava, se lê de volta.
final class _MemoryPreferences implements PreferencesStore {
  Preferences current = const Preferences();

  @override
  Preferences read() => current;

  @override
  Future<void> update(Preferences Function(Preferences current) change) async {
    current = change(current);
  }
}

void main() {
  late ProviderContainer container;
  late _MemoryPreferences preferences;

  HomeState state() => container.read(homeViewModelProvider);
  HomeViewModel model() => container.read(homeViewModelProvider.notifier);

  Future<void> start({bool paired = true, MemoryLedgerJournal? journal}) async {
    preferences = _MemoryPreferences();
    container = ProviderContainer(
      overrides: testOverrides(
        journal: journal ?? MemoryLedgerJournal(samplePlanEvents),
        uplink: paired ? null : const NoLedgerUplink(),
        preferences: preferences,
      ),
    );
    addTearDown(container.dispose);
    container.listen(homeViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  test('com o livro aberto, o Início mostra o mês, o selo e os primeiros '
      'passos', () async {
    await start();
    await container.read(setupStepsProvider.future);

    final ready = state() as HomeReady;
    expect(ready.readOnly, isFalse);
    expect(ready.sync, isNotNull);
    expect(ready.setupSteps, [SetupStep.names, SetupStep.notifications]);
  });

  test('RN-906 · a consulta pela web sem nada lançado é o primeiro uso, e '
      'não a tela de números zerados', () async {
    await start(paired: false, journal: MemoryLedgerJournal());

    expect(state(), isA<HomeFirstUse>());
  });

  test('RN-906 · a consulta pela web mostra, mas não sincroniza nem pede '
      'configuração', () async {
    await start(paired: false);

    final ready = state() as HomeReady;
    expect(ready.readOnly, isTrue);
    expect(ready.sync, isNull);
    expect(ready.setupSteps, isEmpty);
  });

  test('"Agora não" dispensa os primeiros passos, e eles não voltam', () async {
    await start();
    await container.read(setupStepsProvider.future);

    await model().dismissSetup();
    await container.read(setupStepsProvider.future);

    expect((state() as HomeReady).setupSteps, isEmpty);
    expect(preferences.current.setupDismissed, isTrue);
  });
}
