import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_draft.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_form_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/ledger/application/removal_actions.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do cadastro de dívida (ADR-002).
///
/// Cuida de **gravar**: escolhe entre a dívida em parcelas e a dívida por
/// saldo, pede ao caso de uso e transforma a recusa de uma regra no erro do
/// catálogo. A tela só desenha os campos e escuta o estado.
class DebtFormViewModel extends Notifier<DebtFormState> {
  @override
  DebtFormState build() => const DebtFormEditing();

  /// Grava a dívida. Recusa de regra vira o aviso do catálogo; sucesso fecha.
  Future<void> save(DebtDraft draft) async {
    if (state is DebtFormSaving) return;
    state = const DebtFormSaving();
    final result = await _define(draft);
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => const DebtFormSaved(),
      Err(:final failure) => DebtFormEditing(
        problem: FailurePresenter.present(failure),
      ),
    };
  }

  /// Dispensa o aviso: mexer no formulário é começar a resolver o problema.
  void dismissProblem() => state = const DebtFormEditing();

  /// Como a parcelada do [draft] fica, para mostrar antes de guardar. Nulo
  /// enquanto falta o valor, e na dívida de saldo.
  DebtProgress? preview(DebtDraft draft) {
    if (draft.isByBalance) return null;
    final debt = Debt.create(
      id: 'previa',
      creditor: draft.creditor,
      kind: draft.kind,
      installmentAmount: Money.fromCents(draft.amountCents),
      totalInstallments: draft.totalInstallments,
      paidInstallments: draft.paidInstallments,
      dueDay: draft.dueDay,
      firstMonth: _firstMonth(draft),
    ).valueOrNull;
    return debt == null ? null : DebtProgress.typed(debt);
  }

  /// Se a próxima parcela do [draft] vence neste mês.
  bool nextIsThisMonth(DebtDraft draft) =>
      draft.nextIsThisMonth ?? NextInstallment.isStillDue(draft.dueDay, _today);

  /// Apaga [debt], com "Desfazer" na mão. Os pagamentos já lançados ficam.
  Future<void> remove(Debt debt) async {
    if (state is DebtFormSaving) return;
    state = const DebtFormSaving();
    await ref
        .read(removalActionsProvider)
        .remove(
          RetiredKind.debt,
          debt.id,
          message: '${debt.creditor}: dívida apagada',
        );
    if (ref.mounted) state = const DebtFormRemoved();
  }

  LocalDate get _today => ref.read(clockProvider).today();

  Future<Result<Debt>> _define(DebtDraft draft) {
    final service = ref.read(debtsServiceProvider);
    if (draft.isByBalance) {
      return service.defineByBalance(
        replacing: draft.replacing,
        creditor: draft.creditor,
        kind: draft.kind,
        balance: Money.fromCents(draft.balanceCents),
        monthlyPayment: Money.fromCents(draft.amountCents),
        dueDay: draft.dueDay,
        note: draft.cleanNote,
      );
    }
    return service.define(
      replacing: draft.replacing,
      creditor: draft.creditor,
      kind: draft.kind,
      installmentAmount: Money.fromCents(draft.amountCents),
      totalInstallments: draft.totalInstallments,
      paidInstallments: draft.paidInstallments,
      dueDay: draft.dueDay,
      firstMonth: _firstMonth(draft),
      note: draft.cleanNote,
    );
  }

  BudgetMonth _firstMonth(DebtDraft draft) => NextInstallment.firstMonthOf(
    paid: draft.paidInstallments,
    nextIsThisMonth: nextIsThisMonth(draft),
    today: _today,
  );
}

/// O ViewModel do cadastro de dívida. Descartado ao fechar a tela: cada
/// abertura começa sem recusa nenhuma.
final NotifierProvider<DebtFormViewModel, DebtFormState> debtFormProvider =
    NotifierProvider.autoDispose(DebtFormViewModel.new);
