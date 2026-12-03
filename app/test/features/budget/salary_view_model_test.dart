import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/salary/salary_state.dart';
import 'package:cajui/src/features/budget/presentation/salary/salary_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

SalaryDraft _draft({String? id, String name = ' Ana ', int cents = 180000}) =>
    (id: id, name: name, cents: cents, payDay: 5);

void main() {
  late ProviderContainer container;

  void open([List<LedgerEvent> events = const []]) {
    container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(events)),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(salaryViewModelProvider, (_, _) {});
  }

  SalaryViewModel salary() => container.read(salaryViewModelProvider.notifier);
  SalaryState state() => container.read(salaryViewModelProvider);
  Future<BudgetPlan> plan() async =>
      BookFinances.of(await container.read(ledgerProvider.future)).plan;

  test('nasce preenchendo', () {
    open();
    expect(state(), isA<SalaryEditing>());
  });

  test('RN-131 · o primeiro salário de quem nunca teve renda herda o '
      'identificador do app antigo, com o nome sem espaços', () async {
    open();

    await salary().save(_draft());

    expect(state(), isA<SalarySaved>());
    final saved = (await plan()).salaries.single;
    expect(saved.id, BudgetPlan.firstSalaryId);
    expect(saved.name, 'Ana');
    expect(saved.expectedAmount, const Money.fromCents(180000));
    expect(saved.tender, Tender.cash);
  });

  test('RN-131 · se o salário do app antigo já existiu, o novo nasce com '
      'outro identificador', () async {
    open(samplePlanEvents);

    await salary().save(_draft());

    final ids = (await plan()).salaries.map((s) => s.id);
    expect(ids, containsAll([BudgetPlan.firstSalaryId, 'id-0']));
  });

  test('tirar o salário o tira do plano', () async {
    open(samplePlanEvents);

    await salary().remove(BudgetPlan.firstSalaryId);

    expect(state(), isA<SalarySaved>());
    expect((await plan()).salaries, isEmpty);
  });

  test('o segundo toque em "Salvar" não grava outro salário', () async {
    open();

    await Future.wait([salary().save(_draft()), salary().save(_draft())]);

    expect((await plan()).salaries, hasLength(1));
  });
}
