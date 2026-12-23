import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:cajui/src/features/cards/application/card_installments_service.dart';
import 'package:cajui/src/features/cards/presentation/installment_form/installment_form_state.dart';
import 'package:cajui/src/features/ledger/application/removal_actions.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da parcela de cartão em andamento (ADR-002).
class InstallmentFormViewModel extends Notifier<InstallmentFormState> {
  @override
  InstallmentFormState build() => const InstallmentFormEditing();

  /// Como o [draft] fica, para mostrar antes de guardar; nulo sem valor.
  DebtProgress? preview(CreditCard card, CardInstallmentDraft draft) {
    final debt = ref
        .read(cardInstallmentsProvider)
        .preview(card, draft)
        .valueOrNull;
    return debt == null ? null : DebtProgress.typed(debt);
  }

  /// Grava a parcela. O segundo toque enquanto grava não cadastra outra.
  Future<void> save(CreditCard card, CardInstallmentDraft draft) async {
    if (state is InstallmentFormSaving) return;
    state = const InstallmentFormSaving();
    final result = await ref.read(cardInstallmentsProvider).define(card, draft);
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => const InstallmentFormSaved(),
      Err(:final failure) => InstallmentFormEditing(
        problem: FailurePresenter.present(failure),
      ),
    };
  }

  /// Apaga [debt] das próximas faturas, com "Desfazer" na mão.
  Future<void> remove(Debt debt) async {
    if (state is InstallmentFormSaving) return;
    state = const InstallmentFormSaving();
    await ref
        .read(removalActionsProvider)
        .remove(
          RetiredKind.debt,
          debt.id,
          message: '${debt.creditor}: parcela apagada',
        );
    if (ref.mounted) state = const InstallmentFormSaved();
  }

  /// Dispensa o aviso.
  void dismissProblem() => state = const InstallmentFormEditing();
}

/// O ViewModel da parcela. Descartado quando a tela sai.
final NotifierProvider<InstallmentFormViewModel, InstallmentFormState>
installmentFormProvider = NotifierProvider.autoDispose(
  InstallmentFormViewModel.new,
);
