import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O que falta pagar, com "Paguei" em cada conta, e o que já foi pago, com
/// "Desfazer".
class BillsSection extends StatelessWidget {
  /// Cria a seção de [money].
  const new({required this.money, super.key});

  /// O dinheiro de hoje.
  final MoneyNow money;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const CajuiSectionTitle('Falta pagar'),
      CajuiListRow(
        title: 'Total em aberto',
        subtitle: BalanceWords.toPayCaption(money),
        trailing: CajuiAmountText(money.toPay.cents),
      ),
      for (final item in money.open) BillTile(item, key: ValueKey(item.key)),
      if (money.paid.isNotEmpty) ...[
        const CajuiSectionTitle('Já paguei'),
        for (final item in money.paid) BillTile(item, key: ValueKey(item.key)),
      ],
    ],
  );
}
