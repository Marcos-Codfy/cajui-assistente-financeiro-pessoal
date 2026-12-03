import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_state.dart';
import 'package:cajui/src/features/settings/presentation/household_names/household_names_view_model.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/household_book.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;
  late MemoryLedgerJournal journal;

  HouseholdNamesViewModel names() =>
      container.read(householdNamesViewModelProvider.notifier);
  HouseholdNamesEditing state() =>
      container.read(householdNamesViewModelProvider) as HouseholdNamesEditing;
  Future<List<HouseholdNamed>> saved() async =>
      (await journal.readAll()).whereType<HouseholdNamed>().toList();

  Future<void> start([List<LedgerEvent> events = const []]) async {
    journal = MemoryLedgerJournal(events);
    container = ProviderContainer(overrides: testOverrides(journal: journal));
    addTearDown(container.dispose);
    container.listen(householdNamesViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  test('RN-1070 · nome com sobrenome entra, e o campo esvazia', () async {
    await start();

    names().type(testHouseholdName);
    expect(state().canAdd, isTrue);
    await names().add();

    expect(state().names, [testHouseholdName]);
    expect(state().typed, isEmpty);
    expect((await saved()).single.names.names, [testHouseholdName]);
  });

  test('RN-1070 · só o primeiro nome não acende "Incluir" e não grava '
      'nada', () async {
    await start();

    names().type('Marcos');
    await names().add();

    expect(state().canAdd, isFalse);
    expect(await saved(), isEmpty);
  });

  test('RN-1070 · a mesma pessoa abreviada como o banco escreve não entra '
      'de novo, e o apoio diz por quê', () async {
    await start([
      householdOf(const [testHouseholdName]),
    ]);

    names().type('MARCOS V M ARRUDA');

    expect(state().canAdd, isFalse);
    expect(state().helper, 'Já está na lista, como $testHouseholdName.');
  });

  test('o segundo toque em "Incluir" não grava a lista de novo', () async {
    await start();

    names().type(testHouseholdName);
    await Future.wait([names().add(), names().add()]);

    expect(await saved(), hasLength(1));
  });

  test('RN-1070 · tirar grava a lista sem o nome', () async {
    await start([
      householdOf(const [testHouseholdName]),
    ]);

    await names().remove(testHouseholdName);

    expect(state().names, isEmpty);
    expect((await saved()).last.names.names, isEmpty);
  });

  test('RN-1070 · a sugestão do salário vai para o campo com espaço para '
      'o sobrenome, e ainda não acende "Incluir"', () async {
    await start([
      BudgetDefined(
        BudgetPlan(
          salaries: const [
            IncomeSource(
              id: 'cash-income',
              name: 'Salário da Beatriz',
              tender: Tender.cash,
              expectedAmount: Money.fromCents(300000),
              expectedDay: 5,
            ),
          ],
          definedAt: DateTime.utc(2026, 9, 2),
        ),
      ),
    ]);
    expect(state().suggestions, ['Beatriz']);

    final text = names().suggest('Beatriz');

    expect(text, 'Beatriz ');
    expect(state().typed, 'Beatriz ');
    expect(state().canAdd, isFalse);
  });
}
