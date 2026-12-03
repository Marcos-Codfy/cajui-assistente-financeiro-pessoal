import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do "Mês a mês" (ADR-002).
///
/// Ninguém fecha o mês aqui. Os números são calculados pelo domínio dos
/// mesmos fatos a qualquer hora, e um lançamento atrasado corrige o mês dele
/// sozinho (RN-1040). A tela não tem ação: só lê.
class MonthHistoryViewModel extends Notifier<MonthHistoryState> {
  @override
  MonthHistoryState build() {
    final finances = ref.watch(financesProvider);
    final month = ref.watch(todayProvider).budgetMonth;
    final history = finances?.history(month) ?? const [];
    if (history.isEmpty) return const MonthHistoryEmpty();
    return MonthHistoryReady(
      history: history,
      current: month,
      showsChart: history.length > 1,
    );
  }
}

/// O ViewModel do "Mês a mês". Descartado ao fechar a tela.
final NotifierProvider<MonthHistoryViewModel, MonthHistoryState>
monthHistoryViewModelProvider = NotifierProvider.autoDispose(
  MonthHistoryViewModel.new,
);
