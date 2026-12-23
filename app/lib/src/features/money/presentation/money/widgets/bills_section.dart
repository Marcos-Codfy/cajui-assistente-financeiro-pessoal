import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/money/money_state.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O que falta pagar, com "Paguei" em cada conta, e o que já foi pago, com
/// "Desfazer".
class BillsSection extends StatelessWidget {
  /// Cria a seção de [state].
  const new({
    required this.state,
    required this.onPay,
    required this.onUndo,
    super.key,
  });

  /// O dinheiro de hoje.
  final MoneyReady state;

  /// A pessoa tocou em "Paguei".
  final ValueChanged<Obligation> onPay;

  /// A pessoa tocou em "Desfazer".
  final ValueChanged<Obligation> onUndo;

  @override
  Widget build(BuildContext context) {
    final money = state.money;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CajuiSectionTitle('Falta pagar'),
        CajuiListRow(
          title: 'Total em aberto',
          subtitle: BalanceWords.toPayCaption(money),
          trailing: CajuiAmountText(money.toPay.cents),
        ),
        for (final item in money.open) _open(item),
        if (money.paid.isNotEmpty) ...[
          const CajuiSectionTitle('Já paguei'),
          for (final item in money.paid) _paid(item),
        ],
      ],
    );
  }

  Widget _open(Obligation item) => CajuiBillRow(
    key: ValueKey(item.key),
    title: item.name,
    subtitle: BalanceWords.whenOf(item, state.money.today),
    cents: item.open.cents,
    status: item.isLateOn(state.money.today)
        ? CajuiBillStatus.late
        : CajuiBillStatus.open,
    actionLabel: state.readOnly ? null : 'Paguei',
    onAction: () => onPay(item),
  );

  Widget _paid(Obligation item) => CajuiBillRow(
    key: ValueKey(item.key),
    title: item.name,
    subtitle: item.paidAmount.isPositive
        ? 'paga'
        : 'contada no cadastro da dívida',
    cents: item.paidAmount.isPositive
        ? item.paidAmount.cents
        : item.amount.cents,
    status: CajuiBillStatus.paid,
    actionLabel: !state.readOnly && state.undoable.contains(item.key)
        ? 'Desfazer'
        : null,
    onAction: () => onUndo(item),
  );
}
