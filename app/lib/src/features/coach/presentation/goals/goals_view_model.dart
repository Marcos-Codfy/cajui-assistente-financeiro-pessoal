import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/coach/application/coach_service.dart';
import 'package:cajui/src/features/coach/presentation/goals/goals_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel das metas (ADR-002): o estado sai do livro, e as ações vão
/// para os casos de uso.
class GoalsViewModel extends Notifier<GoalsState> {
  @override
  GoalsState build() {
    final finances = ref.watch(financesProvider);
    if (finances == null) return const GoalsLoading();
    return GoalsReady(
      goals: finances.money.openGoals,
      month: ref.watch(todayProvider).budgetMonth,
      readOnly: !ref.watch(ledgerUplinkProvider).isPaired,
    );
  }

  /// Guarda [cents] em [goal].
  Future<void> save(SavingsGoal goal, int cents) =>
      ref.read(coachServiceProvider).save(goal, Money.fromCents(cents));

  /// Tira [cents] de [goal]; `false` quando a meta não tem tudo isso.
  Future<bool> takeOut(SavingsGoal goal, int cents) =>
      ref.read(coachServiceProvider).takeOut(goal, Money.fromCents(cents));
}

/// O ViewModel das metas. Descartado ao fechar a tela.
final NotifierProvider<GoalsViewModel, GoalsState> goalsViewModelProvider =
    NotifierProvider.autoDispose(GoalsViewModel.new);
