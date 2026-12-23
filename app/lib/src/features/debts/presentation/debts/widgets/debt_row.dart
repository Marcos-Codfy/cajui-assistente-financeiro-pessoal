import 'package:cajui/src/features/debts/presentation/shared/debt_ring.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Uma dívida na lista: o anel do que já foi, o que falta e a parcela.
class DebtRow extends StatelessWidget {
  /// Cria a linha de [progress]. [onPressed] abre a dívida.
  const new({required this.progress, required this.onPressed, super.key});

  /// O andamento.
  final DebtProgress progress;

  /// Abre a dívida.
  final VoidCallback onPressed;

  String get _subtitle {
    if (progress.isDone) return 'Quitada';
    final debt = progress.debt;
    final left = 'falta ${BrlFormatter.format(progress.left.cents)}';
    if (!progress.isCountable) return left;
    final when = progress.isPaidThisMonth
        ? 'a deste mês está paga'
        : 'vence dia ${debt.dueDay}';
    return '${progress.paid} de ${debt.totalInstallments} pagas · $left · '
        '$when';
  }

  @override
  Widget build(BuildContext context) {
    final debt = progress.debt;
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: CajuiListRow(
        leading: progress.isCountable
            ? DebtRing(done: progress.paid, total: debt.totalInstallments)
            : const CajuiIcon(CajuiIconData.debt),
        title: debt.creditor,
        subtitle: _subtitle,
        trailing: debt.installmentAmount.isPositive && !progress.isDone
            ? CajuiAmountText(debt.installmentAmount.cents)
            : const CajuiIcon(CajuiIconData.chevronRight),
        semanticLabel: '${debt.creditor}, $_subtitle, abrir',
        onPressed: onPressed,
      ),
    );
  }
}
