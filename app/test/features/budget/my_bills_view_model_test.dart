import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/my_bills_state.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/my_bills_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

final LedgerEvent _titheTen = BudgetDefined(
  BudgetPlan(
    titheBasisPoints: 1000,
    voucher: const Money.fromCents(50000),
    definedAt: DateTime.utc(2026, 9),
  ),
);

void main() {
  late ProviderContainer container;

  Future<void> open({
    List<LedgerEvent> events = const [],
    bool paired = true,
  }) async {
    container = ProviderContainer(
      overrides: testOverrides(
        journal: MemoryLedgerJournal(events),
        uplink: paired ? null : const NoLedgerUplink(),
      ),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(myBillsViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  MyBillsReady ready() =>
      container.read(myBillsViewModelProvider) as MyBillsReady;

  test('o plano vem pronto, e sem dízimo a frase diz que não paga', () async {
    await open(events: samplePlanEvents);

    expect(ready().plan.salaries.single.name, 'Renda');
    expect(ready().titheTitle, 'Não pago dízimo');
    expect(ready().readOnly, isFalse);
  });

  test('com dízimo, a frase diz quanto da renda em dinheiro', () async {
    await open(events: [_titheTen]);

    expect(ready().titheTitle, '10% da renda em dinheiro');
  });

  test('RN-906 · na consulta pela web, as linhas só se leem', () async {
    await open(events: samplePlanEvents, paired: false);

    expect(ready().readOnly, isTrue);
  });

  test('o vale do mês grava no plano em vigor, sem desfazer o resto', () async {
    await open(events: [_titheTen]);

    await container.read(myBillsViewModelProvider.notifier).setVoucher(65000);

    final plan = BookFinances.of(await container.read(ledgerProvider.future))
        .plan;
    expect(plan.voucher, const Money.fromCents(65000));
    expect(plan.titheBasisPoints, 1000);
    expect(ready().plan.voucher, const Money.fromCents(65000));
  });
}
