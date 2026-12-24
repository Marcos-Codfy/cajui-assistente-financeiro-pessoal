import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/budget/presentation/month/month_view_model.dart';
import 'package:cajui/src/features/export/application/month_exporter.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

/// O exportador de mentira: guarda o que recebeu.
final class _Exporter implements MonthExporter {
  final List<MonthExport> received = [];

  @override
  Future<void> export(MonthExport month) async => received.add(month);
}

void main() {
  late ProviderContainer container;
  late _Exporter exporter;

  Future<void> open([List<LedgerEvent> events = const []]) async {
    exporter = _Exporter();
    container = ProviderContainer(
      overrides: [
        ...testOverrides(journal: MemoryLedgerJournal(events)),
        monthExporterProvider.overrideWithValue(exporter),
      ],
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(monthViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  MonthReady ready() => container.read(monthViewModelProvider) as MonthReady;

  test('o mês vem pronto do domínio, no mês de hoje', () async {
    await open(samplePlanEvents);

    expect(ready().budget.month, testToday.budgetMonth);
    expect(ready().money.today, testToday);
    expect(ready().categories, isNotEmpty);
  });

  test('com salário no plano, o dinheiro diz de quem é', () async {
    await open(samplePlanEvents);

    expect(ready().cashSubtitle, 'Renda e extras, já recebidos ou por receber');
  });

  test('sem salário no plano, o dinheiro são as entradas do mês', () async {
    await open();

    expect(ready().cashSubtitle, 'Entradas do mês');
    expect(ready().bills, isEmpty);
  });

  test(
    'os vencimentos do mês vêm por data, com as contas fixas do plano',
    () async {
      await open(samplePlanEvents);

      final bills = ready().bills;
      expect(bills.map((bill) => bill.name), ['Aluguel', 'Internet']);
      expect(bills.first.dueOn?.day, 10);
    },
  );

  test('RN-1090 · levar para planilha manda o mês ao exportador', () async {
    await open(samplePlanEvents);

    await container.read(monthViewModelProvider.notifier).export();

    expect(exporter.received, hasLength(1));
  });
}
