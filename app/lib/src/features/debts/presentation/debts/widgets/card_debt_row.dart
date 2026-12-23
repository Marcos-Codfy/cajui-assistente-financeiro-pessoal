import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/debts/presentation/shared/debt_ring.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Uma parcela que já vem na fatura de um cartão.
class CardDebtRow extends StatelessWidget {
  /// Cria a linha de [item]. [onPressed] abre a compra ou a parcela.
  const new({required this.item, required this.onPressed, super.key});

  /// A parcela e o cartão dela.
  final CardInstallmentLine item;

  /// Abre a compra ou a parcela.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final line = item.line;
    final subtitle =
        '${item.card.name} · parcela ${line.number} de ${line.total} · acaba '
        'em ${DateLabels.month(item.endsIn)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: CajuiListRow(
        leading: DebtRing(done: line.number! - 1, total: line.total!),
        title: line.name,
        subtitle: subtitle,
        trailing: CajuiAmountText(line.amount.cents),
        semanticLabel: '${line.name}, $subtitle, abrir',
        onPressed: onPressed,
      ),
    );
  }
}
