import 'package:cajui/src/features/coach/presentation/month_report/month_report_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O relatório para fora do app: em PDF, ou o mês inteiro em planilha
/// (RN-1090 e RN-1205). Um de cada vez.
class ReportShareRow extends ConsumerStatefulWidget {
  /// Cria os botões do relatório de [month].
  const new({required this.month, this.reading, super.key});

  /// O mês.
  final BudgetMonth month;

  /// A leitura da Juju, que vai junto no PDF.
  final String? reading;

  @override
  ConsumerState<ReportShareRow> createState() => _ReportShareRowState();
}

class _ReportShareRowState extends ConsumerState<ReportShareRow> {
  bool _isBusy = false;

  Future<void> _run(Future<void> Function() export) async {
    setState(() => _isBusy = true);
    try {
      await export();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.read(
      monthReportViewModelProvider(widget.month).notifier,
    );
    return Row(
      spacing: CajuiSpacing.sm,
      children: [
        for (final (label, export) in [
          ('PDF', () => report.exportPdf(widget.reading)),
          ('Planilha', report.exportSheet),
        ])
          Expanded(
            child: CajuiButton(
              label: label,
              variant: CajuiButtonVariant.secondary,
              expand: true,
              onPressed: _isBusy ? null : () => _run(export),
            ),
          ),
      ],
    );
  }
}
