import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/application/pending_capture.dart';
import 'package:cajui/src/features/receipts/application/receipt_providers.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/capture_confirm_state.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/capture_confirm_view_model.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/household_book.dart';
import '../../support/pick_document.dart';
import '../../support/test_scope.dart';

/// Uma compra de R$ 6,00, lida em 12/09/2026.
final _capture = Capture(
  source: PendingCapture(id: 'c1', receivedOn: testToday, text: 'Compra'),
  proposal: proposalOf(
    DocumentKind.purchase,
    amount: const Money.fromCents(600),
  ),
);

void main() {
  late ProviderContainer container;

  CaptureConfirmViewModel confirm() =>
      container.read(captureConfirmViewModelProvider(_capture).notifier);
  CaptureConfirmState state() =>
      container.read(captureConfirmViewModelProvider(_capture));

  setUp(() {
    container = ProviderContainer(overrides: testOverrides());
    addTearDown(container.dispose);
    container.listen(captureConfirmViewModelProvider(_capture), (_, _) {});
  });

  test('enquanto o livro abre, a conferência espera', () async {
    // Um aparelho recém-aberto: o livro ainda não foi lido do disco.
    final opening = ProviderContainer(overrides: testOverrides());
    addTearDown(opening.dispose);
    final provider = captureConfirmViewModelProvider(_capture);
    opening.listen(provider, (_, _) {});

    expect(opening.read(provider), isA<CaptureConfirmLoading>());
    await opening.read(ledgerProvider.future);
    expect(opening.read(provider), isA<CaptureConfirmReady>());
  });

  test('o formulário vem preenchido com o que a leitura resolveu', () async {
    await container.read(ledgerProvider.future);

    final ready = state() as CaptureConfirmReady;
    expect(ready.draft.amountCents, 600);
    expect(ready.draft.occurredOn, LocalDate(2026, 9, 12));
    expect(ready.draft.captureId, 'c1');
    expect(ready.today, testToday);
  });

  test('o rascunho é montado uma vez só: o livro mudar não apaga o que a '
      'pessoa corrigiu', () async {
    await container.read(ledgerProvider.future);
    final before = (state() as CaptureConfirmReady).draft;

    await container
        .read(ledgerProvider.notifier)
        .append(householdOf(const [testHouseholdName]));
    await container.read(ledgerProvider.future);

    final after = state() as CaptureConfirmReady;
    expect(after.book.householdNames.names, [testHouseholdName]);
    expect(after.draft, same(before));
  });

  test('"Conferir depois" guarda a captura em "Para conferir"', () async {
    await container.read(ledgerProvider.future);

    await confirm().defer();

    final pending = await container.read(captureShelfProvider).pending();
    expect(pending.single.id, 'c1');
  });

  test('RN-723 · "Descartar" não grava nada e não deixa pendência', () async {
    await container.read(ledgerProvider.future);

    await confirm().discard();

    final book = await container.read(ledgerProvider.future);
    expect(book.entries, isEmpty);
    expect(await container.read(captureShelfProvider).pending(), isEmpty);
  });
}
