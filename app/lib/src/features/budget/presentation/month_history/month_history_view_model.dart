import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do "Mês a mês" (ADR-002): os meses e o que dizer do escolhido.
class MonthHistoryViewModel extends Notifier<MonthHistoryState> {
  BudgetMonth? _chosen;

  @override
  MonthHistoryState build() =>
      _stateOf(ref.watch(financesProvider), ref.watch(todayProvider));

  MonthHistoryState _stateOf(Finances? finances, LocalDate today) {
    final month = today.budgetMonth;
    final history = finances?.history(month) ?? const [];
    if (finances == null || history.isEmpty) return const MonthHistoryEmpty();
    return MonthHistoryReady(
      history: history,
      current: month,
      selected: MonthFeedback.of(finances, _chosen ?? month, history: history),
      streak: MonthFeedback.streakOf(history, month),
      toPay: finances.moneyOn(today).toPay,
    );
  }

  /// Mostra o que dizer de [month].
  void choose(BudgetMonth month) {
    _chosen = month;
    state = _stateOf(ref.read(financesProvider), ref.read(todayProvider));
  }
}

/// O ViewModel do "Mês a mês". Descartado ao fechar a tela.
final NotifierProvider<MonthHistoryViewModel, MonthHistoryState>
monthHistoryViewModelProvider = NotifierProvider.autoDispose(
  MonthHistoryViewModel.new,
);
