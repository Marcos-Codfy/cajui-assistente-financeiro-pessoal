import 'package:cajui/src/features/coach/application/month_report_provider.dart';
import 'package:cajui/src/features/export/application/export_month.dart';
import 'package:cajui/src/features/export/application/report_exporter.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// O ViewModel do relatório de um mês (ADR-002): os números vêm do domínio, e
/// os arquivos, dos exportadores.
class MonthReportViewModel extends Notifier<MonthReport?> {
  /// Cria o ViewModel do mês [month].
  new(this.month);

  /// O mês.
  final BudgetMonth month;

  @override
  MonthReport? build() => ref.watch(monthReportProvider(month));

  /// O relatório em PDF, com a leitura [reading] da Juju, quando há.
  Future<void> exportPdf(String? reading) async {
    final report = state;
    if (report == null) return;
    await ref.read(reportExporterProvider).export(report, reading: reading);
  }

  /// O mês inteiro em planilha (RN-1090).
  Future<void> exportSheet() => ref.read(exportMonthProvider).call(month);
}

/// O ViewModel do relatório. Descartado ao fechar a tela.
final NotifierProviderFamily<MonthReportViewModel, MonthReport?, BudgetMonth>
monthReportViewModelProvider = NotifierProvider.autoDispose.family(
  MonthReportViewModel.new,
);
