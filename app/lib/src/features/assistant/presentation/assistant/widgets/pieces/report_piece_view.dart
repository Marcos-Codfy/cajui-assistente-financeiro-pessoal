import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/application/month_report_provider.dart';
import 'package:cajui/src/features/coach/application/report_words.dart';
import 'package:cajui/src/features/coach/presentation/coach_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A capa do relatório na conversa (RN-1205): o resultado do mês e as
/// maiores despesas; o toque abre o relatório inteiro.
class ReportPieceView extends ConsumerWidget {
  /// Cria a capa do mês [month], com a leitura [reading] da Juju.
  const new({required this.month, required this.reading, super.key});

  /// O mês.
  final BudgetMonth month;

  /// O texto da resposta, que é a leitura do relatório.
  final String reading;

  static const _most = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(monthReportProvider(month));
    if (report == null) return const CajuiSkeleton(height: 148);
    return CajuiReportCover(
      title: ReportWords.title(report),
      headline: ReportWords.headline(report),
      bars: ReportWords.sharesOf(report.period.categories.take(_most)),
      actionLabel: 'Abrir o relatório',
      onPressed: () => unawaited(
        context
            .coordinator(coachCoordinatorProvider)
            .openMonthReport(month, reading: reading),
      ),
    );
  }
}
