import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_state.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;

  DebtsState state() => container.read(debtsViewModelProvider);

  Future<void> start({bool paired = true}) async {
    container = ProviderContainer(
      overrides: testOverrides(
        journal: MemoryLedgerJournal(samplePlanEvents),
        uplink: paired ? null : const NoLedgerUplink(),
      ),
    );
    addTearDown(container.dispose);
    container.listen(debtsViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  Future<void> loan(String creditor, {int total = 12, int paid = 5}) =>
      container
          .read(debtsServiceProvider)
          .define(
            creditor: creditor,
            kind: DebtKind.loan,
            installmentAmount: const Money.fromCents(21200),
            totalInstallments: total,
            paidInstallments: paid,
            dueDay: 15,
            firstMonth: testToday.budgetMonth.addMonths(-paid),
          );

  test('sem dívida, a lista fica vazia e convida a cadastrar', () async {
    await start();

    expect(state(), isA<DebtsEmpty>());
    expect(state().canRegister, isTrue);
  });

  test(
    'RN-540 · as abertas vêm na ordem da fila, com o total e o fim',
    () async {
      await start();
      await loan('Empréstimo A');
      await loan('Empréstimo B');

      final listed = state() as DebtsListed;
      final open = listed.overview.open;
      expect(open.map((each) => each.debt.creditor), [
        'Empréstimo A',
        'Empréstimo B',
      ]);
      expect(listed.overview.done, isEmpty);
      expect(listed.overview.left, open.first.left + open.last.left);
      expect(listed.overview.freeIn, testToday.budgetMonth.addMonths(6));
    },
  );

  test('RN-1030 · a dívida quitada sai da fila e vai para as '
      'quitadas', () async {
    await start();
    await loan('Empréstimo quitado', total: 5);

    final listed = state() as DebtsListed;
    expect(listed.overview.open, isEmpty);
    expect(listed.overview.done.single.left, Money.zero);
    expect(listed.overview.freeIn, isNull);
  });

  test('a consulta pela web não oferece cadastrar', () async {
    await start(paired: false);

    expect(state().canRegister, isFalse);
  });
}
