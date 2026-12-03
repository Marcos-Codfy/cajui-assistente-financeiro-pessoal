import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/entry_detail_state.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/entry_detail_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/card_fixtures.dart';
import '../../support/test_scope.dart';

const _id = 'mercado';

void main() {
  late ProviderContainer container;

  EntryDetailState state() => container.read(entryDetailViewModelProvider(_id));
  EntryDetailViewModel model() =>
      container.read(entryDetailViewModelProvider(_id).notifier);

  setUp(() async {
    container = ProviderContainer(
      overrides: testOverrides(
        journal: cardJournal(testCard(), purchases: [cardPurchase()]),
      ),
    );
    addTearDown(container.dispose);
    container.listen(entryDetailViewModelProvider(_id), (_, _) {});
    await container.read(ledgerProvider.future);
  });

  test('RN-208 · mostra o lançamento com a categoria e o dia, e oferece o '
      'estorno de quem ainda tem o que voltar', () {
    final ready = state() as EntryDetailReady;

    expect(ready.entry.id, _id);
    expect(ready.caption, contains(' · '));
    expect(ready.canReverse, isTrue);
    expect(ready.confirmingCancel, isFalse);
  });

  test('RN-995 · o primeiro toque arma, o segundo cancela', () async {
    model().armCancel();
    expect((state() as EntryDetailReady).confirmingCancel, isTrue);

    expect(await model().confirmCancel(), isTrue);

    expect(state(), isA<EntryDetailGone>());
    final book = await container.read(ledgerProvider.future);
    expect(book.entryOf(_id), isNull);
  });

  test('RN-995 · sem armar, nada é cancelado', () async {
    expect(await model().confirmCancel(), isFalse);

    expect(state(), isA<EntryDetailReady>());
  });

  test('"Manter" desarma o botão', () {
    model()
      ..armCancel()
      ..keep();

    expect((state() as EntryDetailReady).confirmingCancel, isFalse);
  });

  test('o botão armado sobrevive a um livro novo chegando', () async {
    model().armCancel();

    await container
        .read(ledgerProvider.notifier)
        .defineCard(name: 'Outro cartão', closingDay: 10, dueDay: 20);

    expect((state() as EntryDetailReady).confirmingCancel, isTrue);
  });

  test('o segundo toque em "Confirmar" enquanto o primeiro grava não '
      'cancela de novo', () async {
    model().armCancel();

    final results = await Future.wait([
      model().confirmCancel(),
      model().confirmCancel(),
    ]);

    expect(results, [isTrue, isFalse]);
  });
}
