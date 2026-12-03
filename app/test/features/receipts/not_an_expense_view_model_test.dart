import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/application/pending_capture.dart';
import 'package:cajui/src/features/receipts/application/receipt_providers.dart';
import 'package:cajui/src/features/receipts/presentation/not_an_expense/not_an_expense_state.dart';
import 'package:cajui/src/features/receipts/presentation/not_an_expense/not_an_expense_view_model.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/pick_document.dart';
import '../../support/test_scope.dart';

/// Um comprovante do tipo [kind], de R$ 150,00, lido em 12/09/2026.
Capture _read(DocumentKind kind) => Capture(
  source: PendingCapture(id: 'c1', receivedOn: testToday, text: 'Pix'),
  proposal: proposalOf(kind, amount: const Money.fromCents(15000)),
);

void main() {
  late ProviderContainer container;

  setUp(() async {
    container = ProviderContainer(overrides: testOverrides());
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
  });

  Future<void> addCard(String name) => container
      .read(ledgerProvider.notifier)
      .defineCard(name: name, closingDay: 5, dueDay: 12);

  NotAnExpenseViewModel open(Capture capture) {
    container.listen(notAnExpenseViewModelProvider(capture), (_, _) {});
    return container.read(notAnExpenseViewModelProvider(capture).notifier);
  }

  NotAnExpenseReady stateOf(Capture capture) =>
      container.read(notAnExpenseViewModelProvider(capture))
          as NotAnExpenseReady;

  test('RN-756 · pagamento de fatura com um cartão só já sabe qual é a '
      'fatura, e diz o que foi lido', () async {
    await addCard('Roxinho');
    final capture = _read(DocumentKind.statementPayment);
    open(capture);

    final state = stateOf(capture);
    expect(state.isCardPayment, isTrue);
    expect(state.card?.name, 'Roxinho');
    expect(state.cardChoices, isEmpty);
    expect(state.canOpenStatement, isTrue);
    expect(state.readSummary, startsWith(r'Li R$'));
  });

  test('RN-756 · com dois cartões a pessoa escolhe, e a ida à fatura troca '
      'a saída principal por "Pronto"', () async {
    await addCard('Roxinho');
    await addCard('Azul');
    final capture = _read(DocumentKind.statementPayment);
    final viewModel = open(capture);
    expect(stateOf(capture).card, isNull);
    expect(stateOf(capture).canOpenStatement, isFalse);

    viewModel.chooseCard(stateOf(capture).cardChoices.last);
    expect(stateOf(capture).card?.name, 'Azul');

    viewModel.statementVisited();
    expect(stateOf(capture).visited, isTrue);
    expect(stateOf(capture).canOpenStatement, isFalse);
  });

  test('RN-759 · transferência entre contas suas não pede cartão', () async {
    await addCard('Roxinho');
    final capture = _read(DocumentKind.ownTransfer);
    open(capture);

    expect(stateOf(capture).isCardPayment, isFalse);
    expect(stateOf(capture).canOpenStatement, isFalse);
  });

  test('a escolha do cartão sobrevive a uma mudança no livro', () async {
    await addCard('Roxinho');
    await addCard('Azul');
    final capture = _read(DocumentKind.statementPayment);
    open(capture).chooseCard(stateOf(capture).cardChoices.first);

    await addCard('Verde');

    expect(stateOf(capture).card?.name, 'Roxinho');
    expect(stateOf(capture).cardChoices, hasLength(3));
  });

  test('RN-723 · "Não lançar" fecha a captura sem gravar nada', () async {
    final capture = _read(DocumentKind.ownTransfer);
    await open(capture).discard();

    final book = await container.read(ledgerProvider.future);
    expect(book.entries, isEmpty);
    expect(await container.read(captureShelfProvider).pending(), isEmpty);
  });
}
