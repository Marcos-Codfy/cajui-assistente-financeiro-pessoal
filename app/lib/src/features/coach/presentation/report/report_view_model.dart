import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/coach/presentation/report/report_state.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do relatório (ADR-002): escolhe os dias e pergunta ao
/// domínio.
class ReportViewModel extends Notifier<ReportState> {
  bool _isMonth = false;

  @override
  ReportState build() {
    final finances = ref.watch(financesProvider);
    if (finances == null) return const ReportLoading();
    return _of(finances, ref.watch(todayProvider));
  }

  ReportState _of(Finances finances, LocalDate today) => ReportReady(
    report: PeriodReport.of(
      finances,
      _isMonth ? DayRange.monthToDate(today) : DayRange.weekEnding(today),
      today: today,
    ),
    isMonth: _isMonth,
    step: NextStep.of(finances, today),
    pace: _isMonth ? MonthPace.of(finances, today) : null,
  );

  /// Troca entre a semana e o mês.
  void show({required bool month}) {
    final finances = ref.read(financesProvider);
    if (finances == null || month == _isMonth) return;
    _isMonth = month;
    state = _of(finances, ref.read(todayProvider));
  }
}

/// O ViewModel do relatório. Descartado ao fechar a tela.
final NotifierProvider<ReportViewModel, ReportState> reportViewModelProvider =
    NotifierProvider.autoDispose(ReportViewModel.new);
