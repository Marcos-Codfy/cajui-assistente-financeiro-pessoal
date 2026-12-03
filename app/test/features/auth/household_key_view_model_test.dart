import 'package:cajui/src/features/auth/presentation/household_key/household_key_state.dart';
import 'package:cajui/src/features/auth/presentation/household_key/household_key_view_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_household_key.dart';
import '../../support/test_scope.dart';

const _key = 'chave-de-acesso-de-teste-com-tamanho-bom';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String?> copied;

  ProviderContainer containerWith(String? key) {
    final container = ProviderContainer(
      overrides: testOverrides(householdKey: FakeHouseholdKey(key)),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(householdKeyViewModelProvider, (_, _) {});
    return container;
  }

  setUp(() {
    copied = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String?);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
  });

  test('ADR-020 · a chave nasce escondida', () {
    final container = containerWith(_key);

    final state = container.read(householdKeyViewModelProvider);
    expect(state, isA<HouseholdKeyAvailable>());
    expect((state as HouseholdKeyAvailable).shown, isFalse);
    expect(state.key, _key);
  });

  test('ADR-020 · "Mostrar" e "Esconder" alternam sem trocar a chave', () {
    final container = containerWith(_key);
    container.read(householdKeyViewModelProvider.notifier).toggleVisibility();
    final shown = container.read(householdKeyViewModelProvider);
    expect((shown as HouseholdKeyAvailable).shown, isTrue);

    container.read(householdKeyViewModelProvider.notifier).toggleVisibility();
    final hidden = container.read(householdKeyViewModelProvider);
    expect((hidden as HouseholdKeyAvailable).shown, isFalse);
    expect(hidden.key, _key);
  });

  test('copiar não exige mostrar: a chave vai inteira para a área de '
      'transferência', () async {
    final container = containerWith(_key);

    final done = await container
        .read(householdKeyViewModelProvider.notifier)
        .copy();

    expect(done, isTrue);
    expect(copied, [_key]);
    final state = container.read(householdKeyViewModelProvider);
    expect((state as HouseholdKeyAvailable).shown, isFalse);
  });

  test('app montado sem chave: nada a mostrar nem a copiar', () async {
    final container = containerWith(null);
    final viewModel = container.read(householdKeyViewModelProvider.notifier)
      ..toggleVisibility();
    final done = await viewModel.copy();

    expect(
      container.read(householdKeyViewModelProvider),
      isA<HouseholdKeyMissing>(),
    );
    expect(done, isFalse);
    expect(copied, isEmpty);
  });
}
