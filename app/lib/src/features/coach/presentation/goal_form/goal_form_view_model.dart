import 'package:cajui/src/features/coach/application/coach_service.dart';
import 'package:cajui/src/features/coach/presentation/goal_form/goal_form_state.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel de criar ou mudar uma meta (ADR-002).
class GoalFormViewModel extends Notifier<GoalFormState> {
  /// Cria o ViewModel de [_goal]; nula é meta nova.
  new(this._goal);

  final SavingsGoal? _goal;

  /// Até quantos meses à frente dá para marcar o prazo.
  static const _horizon = 60;

  @override
  GoalFormState build() => GoalFormEditing((
    name: _goal?.name ?? '',
    cents: _goal?.target.cents ?? 0,
    byMonth: _goal?.byMonth,
  ));

  /// Os meses que dá para escolher como prazo, a partir deste.
  List<BudgetMonth> get months {
    final current = ref.read(todayProvider).budgetMonth;
    return [
      for (var ahead = 0; ahead < _horizon; ahead++) current.addMonths(ahead),
    ];
  }

  /// O nome mudou.
  void rename(String name) => _edit((
    name: name,
    cents: state.draft.cents,
    byMonth: state.draft.byMonth,
  ));

  /// Quanto juntar.
  void changeTarget(int cents) => _edit((
    name: state.draft.name,
    cents: cents,
    byMonth: state.draft.byMonth,
  ));

  /// Até quando; nulo tira o prazo.
  void chooseMonth(BudgetMonth? month) =>
      _edit((name: state.draft.name, cents: state.draft.cents, byMonth: month));

  void _edit(GoalDraft draft) {
    if (state is GoalFormEditing) state = GoalFormEditing(draft);
  }

  /// Grava a meta.
  Future<void> save() =>
      state.canSave ? _keep(isClosed: false) : Future.value();

  /// Encerra a meta. O que já foi guardado continua fora do saldo.
  Future<void> close() => _keep(isClosed: true);

  Future<void> _keep({required bool isClosed}) async {
    if (state is! GoalFormEditing) return;
    final known = _goal;
    // Encerrar não é editar: o que estava no formulário sem guardar fica de
    // fora.
    final draft = isClosed && known != null
        ? (name: known.name, cents: known.target.cents, byMonth: known.byMonth)
        : state.draft;
    state = GoalFormSaving(state.draft);
    await ref
        .read(coachServiceProvider)
        .defineGoal(
          name: draft.name.trim(),
          target: Money.fromCents(draft.cents),
          byMonth: draft.byMonth,
          known: known,
          isClosed: isClosed,
        );
    if (ref.mounted) state = GoalFormSaved(state.draft);
  }
}

/// O ViewModel de uma meta. Descartado ao fechar a tela.
final NotifierProviderFamily<GoalFormViewModel, GoalFormState, SavingsGoal?>
goalFormViewModelProvider = NotifierProvider.autoDispose.family(
  GoalFormViewModel.new,
);
