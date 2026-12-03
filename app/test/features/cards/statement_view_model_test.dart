import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/card_fixtures.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;
  late CreditCard card;

  StatementState state() => container.read(statementViewModelProvider(card));
  StatementViewModel model() =>
      container.read(statementViewModelProvider(card).notifier);

  void start(MemoryLedgerJournal journal) {
    container = ProviderContainer(overrides: testOverrides(journal: journal));
    addTearDown(container.dispose);
    container.listen(statementViewModelProvider(card), (_, _) {});
  }

  setUp(() => card = testCard(limitCents: 100000));

  test('enquanto o livro abre, a tela já mostra o nome do cartão', () {
    start(cardJournal(card));

    expect(state(), isA<StatementLoading>());
    expect((state() as StatementLoading).title, 'Cartão da casa');
  });

  test('RN-330 · a compra aparece na fatura aberta, calculada', () async {
    start(cardJournal(card, purchases: [cardPurchase()]));
    await container.read(ledgerProvider.future);

    final ready = state() as StatementReady;
    expect(ready.nothingYet, isFalse);
    final part = ready.parts.single;
    expect(part.title, startsWith('Fatura aberta · fecha em'));
    expect(part.view.statement.total, const Money.fromCents(80000));
    expect(ready.limit, isNotNull);
  });

  test('cartão sem compra: nenhuma fatura para mostrar', () async {
    start(cardJournal(card));
    await container.read(ledgerProvider.future);

    final ready = state() as StatementReady;
    expect(ready.nothingYet, isTrue);
    expect(ready.parts, isEmpty);
  });

  test('RN-340 · pagar a fatura é liquidação: nenhuma despesa nova', () async {
    start(cardJournal(card, purchases: [cardPurchase()]));
    final before = await container.read(ledgerProvider.future);
    final part = (state() as StatementReady).parts.single;

    await model().settle(part.view, const Money.fromCents(80000));

    final after = await container.read(ledgerProvider.future);
    expect(after.settlements, hasLength(1));
    expect(after.settlements.single.amount, const Money.fromCents(80000));
    expect(after.entries, hasLength(before.entries.length));
    final paid = (state() as StatementReady).parts.single;
    expect(paid.view.openBalance, Money.zero);
  });

  test(
    'o cartão alterado aparece com o nome novo sem reabrir a fatura',
    () async {
      start(cardJournal(card));
      await container.read(ledgerProvider.future);

      await container
          .read(ledgerProvider.notifier)
          .defineCard(
            id: card.id,
            name: 'Cartão novo',
            closingDay: card.closingDay,
            dueDay: card.dueDay,
            creditLimit: card.creditLimit,
          );

      expect((state() as StatementReady).card.name, 'Cartão novo');
    },
  );
}
