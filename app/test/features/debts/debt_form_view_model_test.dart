import 'package:cajui/src/features/debts/presentation/debt_form/debt_draft.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_form_state.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_form_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_scope.dart';

DebtDraft _installments({int paid = 0, int total = 12, int amount = 15000}) =>
    DebtDraft(
      creditor: 'Loja do Bairro',
      amountCents: amount,
      totalInstallments: total,
      paidInstallments: paid,
      nextIsThisMonth: true,
    );

DebtDraft _byBalance({int balance = 90000, int payment = 0}) => DebtDraft(
  creditor: 'Conta atrasada',
  kind: DebtKind.overdueBill,
  amountCents: payment,
  balanceCents: balance,
  note: '  combinado por mensagem  ',
);

void main() {
  late ProviderContainer container;

  DebtFormViewModel form() => container.read(debtFormProvider.notifier);
  DebtFormState state() => container.read(debtFormProvider);
  Future<List<Debt>> debts() async =>
      (await container.read(ledgerProvider.future)).debts;

  setUp(() {
    container = ProviderContainer(overrides: testOverrides());
    addTearDown(container.dispose);
    container.listen(debtFormProvider, (_, _) {});
  });

  test(
    'RN-501 · a dívida em parcelas é gravada, e a tela pode fechar',
    () async {
      await form().save(_installments());

      expect(state(), isA<DebtFormSaved>());
      final saved = (await debts()).single;
      expect(saved.creditor, 'Loja do Bairro');
      expect(saved.totalInstallments, 12);
    },
  );

  test('RN-1002 · a dívida por saldo pode nascer sem pagar nada por mês, e a '
      'observação sai sem as pontas', () async {
    await form().save(_byBalance());

    expect(state(), isA<DebtFormSaved>());
    expect((await debts()).single.note, 'combinado por mensagem');
  });

  test(
    'RN-531 · o mês da primeira parcela conta para trás as já pagas',
    () async {
      await form().save(_installments(paid: 3));

      final saved = (await debts()).single;
      expect(saved.firstMonth, testToday.budgetMonth.addMonths(-3));
    },
  );

  test('mais parcelas pagas que o total é recusado pelo domínio, com a frase '
      'do catálogo, e nada é gravado', () async {
    await form().save(_installments(paid: 13));

    final editing = state() as DebtFormEditing;
    expect(editing.problem, isNotNull);
    expect(await debts(), isEmpty);
  });

  test('dispensar o aviso volta a editar sem recusa', () async {
    await form().save(_installments(paid: 13));

    form().dismissProblem();

    expect((state() as DebtFormEditing).problem, isNull);
  });

  test('o segundo toque antes de gravar não cadastra outra dívida', () async {
    final first = form().save(_installments());
    final second = form().save(_installments());
    await Future.wait([first, second]);

    expect(await debts(), hasLength(1));
  });

  test('a prévia diz quantas faltam, quanto e quando acaba', () {
    final preview = form().preview(_installments(paid: 3))!;

    expect(preview.installmentsLeft, 9);
    expect(preview.left, const Money.fromCents(135000));
    expect(preview.endsIn, testToday.budgetMonth.addMonths(8));
    expect(form().preview(_installments(amount: 0)), isNull);
  });

  test('RN-350 · corrigir troca a mesma dívida, sem criar outra', () async {
    await form().save(_installments(paid: 3));
    final saved = (await debts()).single;

    await form().save(
      DebtDraft.correcting(
        DebtProgress.of(saved, today: testToday),
        testToday,
      ).copyWith(creditor: 'Loja nova', amountCents: 20000),
    );

    final corrected = (await debts()).single;
    expect(corrected.id, saved.id);
    expect(corrected.creditor, 'Loja nova');
    expect(corrected.installmentAmount, const Money.fromCents(20000));
  });
}
