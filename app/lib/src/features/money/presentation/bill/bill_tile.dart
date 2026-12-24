import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/application/bill_actions.dart';
import 'package:cajui/src/features/money/application/money_service.dart';
import 'package:cajui/src/features/money/presentation/money_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uma conta do mês, com "Paguei" ou "Desfazer". É a mesma no Início, em
/// Meu dinheiro, em Meu mês e na dívida: o mesmo toque faz a mesma coisa em
/// qualquer lugar.
class BillTile extends ConsumerWidget {
  /// Cria a linha de [item].
  const new(this.item, {super.key});

  /// A conta.
  final Obligation item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final canWrite = ref.watch(ledgerUplinkProvider).isPaired;
    final book = ref.watch(ledgerProvider).value;
    if (!item.isPaid) return _open(context, ref, today, canWrite: canWrite);
    final undoable =
        canWrite && book != null && MoneyService.canUndo(item, book);
    return CajuiBillRow(
      title: item.name,
      subtitle: item.paidAmount.isPositive
          ? 'paga'
          : 'contada no cadastro da dívida',
      cents: item.paidAmount.isPositive
          ? item.paidAmount.cents
          : item.amount.cents,
      status: CajuiBillStatus.paid,
      actionLabel: undoable ? 'Desfazer' : null,
      onAction: () {
        CajuiFeedbackScope.of(context).undone();
        unawaited(ref.read(billActionsProvider).undo(item));
      },
    );
  }

  Widget _open(
    BuildContext context,
    WidgetRef ref,
    LocalDate today, {
    required bool canWrite,
  }) => CajuiBillRow(
    title: item.name,
    subtitle: BalanceWords.whenOf(item, today),
    cents: item.open.cents,
    status: item.isLateOn(today) ? CajuiBillStatus.late : CajuiBillStatus.open,
    actionLabel: canWrite ? 'Paguei' : null,
    onAction: () => unawaited(_pay(context, ref)),
    onPressed: canWrite ? () => unawaited(_openPay(context)) : null,
  );

  Future<void> _openPay(BuildContext context) =>
      context.coordinator(moneyCoordinatorProvider).openPay(item);

  Future<void> _pay(BuildContext context, WidgetRef ref) async {
    if (!BillActions.isOneTap(item)) return await _openPay(context);
    final feedback = CajuiFeedbackScope.of(context);
    final paid = await ref.read(billActionsProvider).pay(item);
    if (paid) return feedback.saved();
    // A tela de pagamento diz o que a regra recusou e deixa corrigir.
    if (context.mounted) await _openPay(context);
  }
}
