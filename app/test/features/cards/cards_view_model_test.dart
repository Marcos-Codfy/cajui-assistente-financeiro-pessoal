import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/card_fixtures.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

void main() {
  Future<CardsState> open(
    MemoryLedgerJournal journal, {
    bool paired = true,
  }) async {
    final container = ProviderContainer(
      overrides: testOverrides(
        journal: journal,
        uplink: paired ? null : const NoLedgerUplink(),
      ),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(cardsViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
    final state = container.read(cardsViewModelProvider);
    return state;
  }

  test('sem cartão, a carteira fica vazia e convida a cadastrar', () async {
    final state = await open(MemoryLedgerJournal(samplePlanEvents));

    expect(state, isA<CardsEmpty>());
    expect(state.canRegister, isTrue);
  });

  test('RN-305 · com limite, a linha diz quanto usei e quanto sobra', () async {
    final state = await open(
      cardJournal(testCard(limitCents: 100000), purchases: [cardPurchase()]),
    );

    final line = (state as CardsWallet).lines.single;
    expect(line.hasLimit, isTrue);
    expect(line.usageText, startsWith('Usei '));
    expect(line.usageText, contains('restam '));
    expect(line.usageText, endsWith('fecha dia 25 · vence dia 5'));
  });

  test('RN-1020 · passar de 80% do limite vira aviso, que descreve sem '
      'alarmar', () async {
    final state = await open(
      cardJournal(testCard(limitCents: 90000), purchases: [cardPurchase()]),
    );

    final alert = (state as CardsWallet).lines.single.alert;
    expect(alert, isNotNull);
    expect(alert!.what, 'Cartão da casa passou de 80% do limite este mês.');
    expect(alert.meaning, isNotNull);
    expect(alert.what, isNot(contains('!')));
  });

  test('sem limite informado não há sobra nem aviso: só o que passou pelo '
      'cartão e os dias', () async {
    final state = await open(
      cardJournal(testCard(), purchases: [cardPurchase()]),
    );

    final line = (state as CardsWallet).lines.single;
    expect(line.hasLimit, isFalse);
    expect(line.alert, isNull);
    expect(line.usageText, isNot(contains('restam')));
    expect(line.usageText, startsWith('Usei '));
  });

  test(
    'a consulta pela web mostra os cartões, mas não oferece cadastrar',
    () async {
      final state = await open(cardJournal(testCard()), paired: false);

      expect(state, isA<CardsWallet>());
      expect(state.canRegister, isFalse);
    },
  );
}
