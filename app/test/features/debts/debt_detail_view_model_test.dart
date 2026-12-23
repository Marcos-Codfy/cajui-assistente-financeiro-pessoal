import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_state.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;

  DebtDetailState state(String id) =>
      container.read(debtDetailViewModelProvider(id));
  DebtDetailViewModel model(String id) =>
      container.read(debtDetailViewModelProvider(id).notifier);
  DebtsService debts() => container.read(debtsServiceProvider);

  void watch(String id) =>
      container.listen(debtDetailViewModelProvider(id), (_, _) {});

  Future<String> loan(String creditor, {int total = 12, int paid = 5}) async =>
      (await debts().define(
        creditor: creditor,
        kind: DebtKind.loan,
        installmentAmount: const Money.fromCents(21200),
        totalInstallments: total,
        paidInstallments: paid,
        dueDay: 15,
        firstMonth: testToday.budgetMonth.addMonths(-paid),
      )).valueOrNull!.id;

  setUp(() async {
    container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(samplePlanEvents)),
    );
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
  });

  test('dívida que não existe mais: a tela não tem o que mostrar', () {
    watch('debt-que-nao-existe');

    expect(state('debt-que-nao-existe'), isA<DebtDetailGone>());
  });

  test('RN-510 RN-541 · o saldo é a soma das parcelas que faltam, e o '
      'andamento conta desde o começo', () async {
    final id = await loan('Empréstimo Banco X');
    watch(id);

    final ready = state(id) as DebtDetailReady;
    final debt = ready.debt;
    expect(ready.owed.isPositive, isTrue);
    expect(debt.totalInstallments, 12);
    expect(ready.progress.paid, 5);
    expect(ready.bill!.detail, 'Parcela 6 de 12');
    expect(ready.caption, startsWith('Termina em'));
    expect(ready.canEdit, isTrue);
  });

  test('"Quitar esta primeiro" passa a dívida para o começo da fila, e as '
      'outras mantêm a ordem', () async {
    final first = await loan('Empréstimo A');
    final second = await loan('Empréstimo B');
    watch(first);
    watch(second);
    expect((state(second) as DebtDetailReady).isFirst, isFalse);

    await model(second).prioritize();

    expect((state(second) as DebtDetailReady).isFirst, isTrue);
    expect((state(first) as DebtDetailReady).isFirst, isFalse);
  });

  test('RN-1030 · zerar o saldo da dívida de saldo a mostra quitada', () async {
    final created = await debts().defineByBalance(
      creditor: 'Conta atrasada',
      kind: DebtKind.overdueBill,
      balance: const Money.fromCents(50000),
      monthlyPayment: const Money.fromCents(10000),
      dueDay: 10,
    );
    final id = created.valueOrNull!.id;
    watch(id);
    expect((state(id) as DebtDetailReady).progress.isCountable, isFalse);

    await model(id).updateBalance(Money.zero);

    final ready = state(id) as DebtDetailReady;
    expect(ready.owed, Money.zero);
    expect(ready.caption, 'Quitada. Fica no histórico.');
  });
}
