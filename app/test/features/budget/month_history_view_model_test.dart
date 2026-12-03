import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

LedgerEvent _income(String id, LocalDate on, int cents) => IncomeReceived(
  IncomeReceipt(
    id: id,
    tender: Tender.cash,
    amount: Money.fromCents(cents),
    receivedOn: on,
  ),
);

void main() {
  late ProviderContainer container;

  MonthHistoryState state() => container.read(monthHistoryViewModelProvider);

  Future<void> open([List<LedgerEvent> events = const []]) async {
    container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(events)),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(monthHistoryViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  test('sem lançamento nem entrada, não há mês para mostrar', () async {
    await open();
    expect(state(), isA<MonthHistoryEmpty>());
  });

  test('um mês só: a linha do mês de hoje, sem barras para comparar', () async {
    await open([_income('a', testToday, 10000)]);

    final ready = state() as MonthHistoryReady;
    expect(ready.history, hasLength(1));
    expect(ready.current, testToday.budgetMonth);
    expect(ready.showsChart, isFalse);
  });

  test('RN-1040 · dois meses: do mais novo ao mais antigo, com as barras, e '
      'cada um com o que entrou nele', () async {
    await open([
      _income('a', testToday, 10000),
      _income('b', LocalDate(2026, 8, 10), 25000),
    ]);

    final ready = state() as MonthHistoryReady;
    expect(ready.showsChart, isTrue);
    expect(ready.history.map((record) => record.month), [
      const BudgetMonth(2026, 9),
      const BudgetMonth(2026, 8),
    ]);
    expect(ready.history.last.cameIn, const Money.fromCents(25000));
  });
}
