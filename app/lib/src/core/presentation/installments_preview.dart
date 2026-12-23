import 'package:cajui/src/core/format/date_labels.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Como o parcelamento fica, enquanto se digita: quanto falta e quando acaba.
class InstallmentsPreview extends StatelessWidget {
  /// Mostra o [progress] digitado; nulo pede o valor.
  const new(this.progress, {super.key});

  /// O andamento digitado.
  final DebtProgress? progress;

  @override
  Widget build(BuildContext context) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: _what,
    meaning: _meaning,
  );

  String get _what {
    final now = progress;
    if (now == null) return 'Digite o valor para ver quando termina.';
    if (now.isDone) return 'Todas as parcelas já foram pagas.';
    final left = BrlFormatter.format(now.left.cents);
    final many = now.installmentsLeft;
    return many == 1
        ? 'Falta 1 parcela: $left'
        : 'Faltam $many de ${now.debt.totalInstallments}: $left';
  }

  String? get _meaning {
    final now = progress;
    final end = now?.endsIn;
    if (now == null || now.isDone || end == null) return null;
    return 'Termina em ${DateLabels.month(end)}.';
  }
}
