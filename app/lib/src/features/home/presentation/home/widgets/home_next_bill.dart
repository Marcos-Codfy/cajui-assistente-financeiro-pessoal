import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// A próxima conta a vencer, com "Paguei" ali mesmo, e o caminho para as
/// outras.
class HomeNextBill extends StatelessWidget {
  /// Cria a chamada das contas em [money].
  const new({required this.money, required this.onAll, super.key});

  /// O dinheiro de hoje.
  final MoneyNow money;

  /// Abre todas as contas em aberto.
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final open = money.open;
    if (open.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillTile(open.first, key: ValueKey(open.first.key)),
        if (open.length > 1)
          CajuiButton(
            label: 'Ver as ${open.length} contas em aberto',
            variant: CajuiButtonVariant.ghost,
            onPressed: onAll,
          ),
        const SizedBox(height: CajuiSpacing.lg),
      ],
    );
  }
}
