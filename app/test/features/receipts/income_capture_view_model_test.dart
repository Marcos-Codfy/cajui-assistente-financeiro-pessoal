import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/application/pending_capture.dart';
import 'package:cajui/src/features/receipts/presentation/income_capture/income_capture_state.dart';
import 'package:cajui/src/features/receipts/presentation/income_capture/income_capture_view_model.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/pick_document.dart';
import '../../support/test_scope.dart';

/// Um plano com o salário de R$ 3.000,00 que cai no dia 10.
final _plan = BudgetDefined(
  BudgetPlan(
    salaries: const [
      IncomeSource(
        id: 'cash-income',
        name: 'Salário da Beatriz',
        tender: Tender.cash,
        expectedAmount: Money.fromCents(300000),
        expectedDay: 10,
      ),
    ],
    definedAt: DateTime.utc(2026, 9, 2),
  ),
);

/// Um Pix recebido de [cents], lido em 12/09/2026.
Capture _received(int cents) => Capture(
  source: PendingCapture(id: 'c1', receivedOn: testToday, text: 'Pix'),
  proposal: proposalOf(
    DocumentKind.incomeReceipt,
    amount: Money.fromCents(cents),
  ),
);

void main() {
  late ProviderContainer container;

  Future<IncomeCaptureViewModel> open(Capture capture) async {
    container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal([_plan])),
    );
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
    container.listen(incomeCaptureViewModelProvider(capture), (_, _) {});
    final viewModel = container.read(
      incomeCaptureViewModelProvider(capture).notifier,
    );
    return viewModel;
  }

  IncomeCaptureState stateOf(Capture capture) =>
      container.read(incomeCaptureViewModelProvider(capture));

  Future<List<IncomeReceipt>> receipts() async =>
      (await container.read(ledgerProvider.future)).receipts;

  test('RN-758 · o valor e o dia de um salário do plano já vêm marcados '
      'como o salário', () async {
    final capture = _received(300000);
    await open(capture);

    final state = stateOf(capture);
    expect(state, isA<IncomeCaptureEditing>());
    expect(state.form.cents, 300000);
    expect(state.form.tender, Tender.cash);
    expect(state.form.salaryId, 'cash-income');
    expect(state.canRecord, isTrue);
  });

  test('RN-758 · registrar grava a renda, e não um gasto', () async {
    final capture = _received(300000);
    final viewModel = await open(capture);
    var recorded = 0;

    await viewModel.record(onRecorded: () => recorded++);

    final saved = await receipts();
    expect(saved.single.amount, const Money.fromCents(300000));
    expect(saved.single.sourceId, 'cash-income');
    expect((await container.read(ledgerProvider.future)).entries, isEmpty);
    expect(recorded, 1);
  });

  test(
    'RN-133 · tocar de novo no salário desmarca: vira entrada avulsa',
    () async {
      final capture = _received(300000);
      final viewModel = await open(capture);

      viewModel.toggleSalary('cash-income');

      expect(stateOf(capture).form.salaryId, isNull);
    },
  );

  test('RN-111 · no vale não há salário para marcar, e a renda entra '
      'como vale', () async {
    final capture = _received(300000);
    final viewModel = await open(capture)
      ..setTender(Tender.mealVoucher);

    expect(stateOf(capture).salaryChoices, isEmpty);
    await viewModel.record();

    final saved = (await receipts()).single;
    expect(saved.tender, Tender.mealVoucher);
    expect(saved.sourceId, isNull);
  });

  test('valor zero não acende "Registrar entrada" e não grava nada', () async {
    final capture = _received(300000);
    final viewModel = await open(capture)
      ..setAmount(0);

    expect(stateOf(capture).canRecord, isFalse);
    await viewModel.record();

    expect(await receipts(), isEmpty);
  });

  test(
    'o segundo toque em "Registrar entrada" não grava outra renda',
    () async {
      final capture = _received(300000);
      final viewModel = await open(capture);

      await Future.wait([viewModel.record(), viewModel.record()]);

      expect(await receipts(), hasLength(1));
    },
  );
}
