import 'package:cajui/src/features/budget/presentation/income/income_state.dart';
import 'package:cajui/src/features/budget/presentation/income/income_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;

  void open({
    Tender tender = Tender.cash,
    List<LedgerEvent> received = const [],
  }) {
    container = ProviderContainer(
      overrides: testOverrides(
        journal: MemoryLedgerJournal([...samplePlanEvents, ...received]),
      ),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(incomeViewModelProvider(tender), (_, _) {});
  }

  IncomeViewModel income([Tender tender = Tender.cash]) =>
      container.read(incomeViewModelProvider(tender).notifier);
  IncomeState state([Tender tender = Tender.cash]) =>
      container.read(incomeViewModelProvider(tender));
  Future<List<IncomeReceipt>> receipts() async =>
      (await container.read(ledgerProvider.future)).receipts;

  test('RN-1006 · abre em "dinheiro extra", hoje, com o campo "O que foi" e '
      'o botão desligado', () async {
    open();
    await container.read(ledgerProvider.future);

    final now = state();
    expect(now.form.salaryId, isNull);
    expect(now.form.balance, isFalse);
    expect(now.form.receivedOn, testToday);
    expect(now.form.salaries.map((s) => s.name), ['Renda']);
    expect(now.showsKind, isTrue);
    expect(now.showsNote, isTrue);
    expect(now.canSave, isFalse);
  });

  test('RN-133 · o extra leva o nome que a pessoa escreveu, e a tela pode '
      'fechar', () async {
    open();
    income().changeAmount(15000);

    await income().save(note: 'Venda');

    expect(state(), isA<IncomeSaved>());
    final receipt = (await receipts()).single;
    expect(receipt.note, 'Venda');
    expect(receipt.sourceId, isNull);
    expect(receipt.amount, const Money.fromCents(15000));
  });

  test('o saldo da conta tem o nome dele, e não o escrito', () async {
    open();
    income()
      ..changeAmount(15000)
      ..chooseOneOff(balance: true);

    expect(state().showsNote, isFalse);
    await income().save(note: 'esquecido');

    expect((await receipts()).single.note, 'Saldo da conta');
  });

  test('RN-131 · o salário de alguém vai com o dono, e sem nome', () async {
    open();
    income()
      ..changeAmount(320000)
      ..chooseSalary(BudgetPlan.firstSalaryId);

    await income().save(note: 'esquecido');

    final receipt = (await receipts()).single;
    expect(receipt.sourceId, BudgetPlan.firstSalaryId);
    expect(receipt.note, isNull);
  });

  test('RN-111 · no vale não há salário nem extra: é o crédito do mês, sem '
      'dono e sem nome', () async {
    open(tender: Tender.mealVoucher);
    income(Tender.mealVoucher).changeAmount(60000);

    expect(state(Tender.mealVoucher).showsKind, isFalse);
    await income(Tender.mealVoucher).save(note: 'esquecido');

    final receipt = (await receipts()).single;
    expect(receipt.tender, Tender.mealVoucher);
    expect(receipt.sourceId, isNull);
    expect(receipt.note, isNull);
  });

  test('valor zero não gera fato, e a tela continua aberta', () async {
    open();

    await income().save(note: '');

    expect(state(), isA<IncomeEditing>());
    expect(await receipts(), isEmpty);
  });

  test(
    'o segundo toque em "Registrar" não registra a renda duas vezes',
    () async {
      open();
      income().changeAmount(15000);

      await Future.wait([income().save(note: ''), income().save(note: '')]);

      expect(await receipts(), hasLength(1));
    },
  );

  test('depois de gravar, mexer no formulário não muda nada', () async {
    open();
    income().changeAmount(15000);
    await income().save(note: '');

    income().chooseTender(Tender.mealVoucher);

    expect(state().form.tender, Tender.cash);
  });

  group('RN-222 · o mesmo dinheiro não entra duas vezes sem aviso', () {
    test('valor igual a um recebimento de perto é mostrado', () async {
      open(received: [_sale]);
      await container.read(ledgerProvider.future);

      income().changeAmount(15000);
      expect(state().form.twin?.note, 'Venda');

      income().changeAmount(15001);
      expect(state().form.twin, isNull);
    });

    test('o vale do mesmo valor é outra moeda, e não repete', () async {
      open(received: [_sale]);
      await container.read(ledgerProvider.future);

      income()
        ..changeAmount(15000)
        ..chooseTender(Tender.mealVoucher);
      expect(state().form.twin, isNull);
    });
  });
}

/// Uma venda já registrada ontem.
final _sale = IncomeReceived(
  IncomeReceipt(
    id: 'venda',
    tender: Tender.cash,
    amount: const Money.fromCents(15000),
    receivedOn: testToday.addDays(-1),
    note: 'Venda',
  ),
);
