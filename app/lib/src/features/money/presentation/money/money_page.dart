import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/money/presentation/money/money_state.dart';
import 'package:cajui/src/features/money/presentation/money/money_view_model.dart';
import 'package:cajui/src/features/money/presentation/money/widgets/bills_section.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Meu dinheiro: quanto há de saldo e o que falta pagar
/// (RN-1136). É a tela em que se diz "paguei".
class MoneyPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  /// A etiqueta do saldo: o número do Painel voa até aqui.
  static const String balanceTag = 'real-balance';

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(moneyViewModelProvider)) {
        MoneyLoading() => CajuiScreen(
          title: 'Meu dinheiro',
          onBack: context.back,
          children: const [CajuiSkeleton(height: 240)],
        ),
        final MoneyReady ready => _ready(context, ref, ready),
      };

  Widget _ready(BuildContext context, WidgetRef ref, MoneyReady state) {
    final model = ref.read(moneyViewModelProvider.notifier);
    final money = state.money;
    const gap = SizedBox(height: CajuiSpacing.lg);
    return CajuiScreen(
      title: 'Meu dinheiro',
      onBack: context.back,
      children: [
        _balance(money),
        if (!state.readOnly) ...[gap, _inform(context, model, money)],
        BillsSection(money: money),
      ],
    );
  }

  static Widget _balance(MoneyNow money) => CajuiStatCard(
    label: BalanceWords.balance,
    cents: money.balance.amount.cents,
    large: true,
    tone: money.balance.amount.isNegative
        ? CajuiAmountTone.shortfall
        : CajuiAmountTone.positive,
    caption: BalanceWords.balanceCaption(money),
    heroTag: balanceTag,
  );

  Widget _inform(BuildContext context, MoneyViewModel model, MoneyNow money) =>
      CajuiButton(
        label: money.balance.isInformed
            ? 'Acertar o saldo'
            : 'Informar o saldo do banco',
        variant: money.balance.isInformed
            ? CajuiButtonVariant.secondary
            : CajuiButtonVariant.primary,
        expand: true,
        onPressed: () => unawaited(_askBalance(context, model, money)),
      );

  Future<void> _askBalance(
    BuildContext context,
    MoneyViewModel model,
    MoneyNow money,
  ) async {
    final feedback = CajuiFeedbackScope.of(context);
    final cents = await context
        .coordinator(budgetCoordinatorProvider)
        .askAmount(
          title: 'Saldo do banco',
          label: 'Quanto há na conta agora',
          explanation:
              'Olhe no app do banco e digite o valor, somando as contas que '
              'você usa no dia a dia. Daqui em diante o Cajuí soma o que '
              'entra e tira o que você paga. Dinheiro guardado e vale '
              'alimentação ficam de fora.',
          initialCents: money.balance.amount.orZeroIfNegative.cents,
        );
    if (cents == null) return;
    await model.informBalance(cents);
    feedback.saved();
  }
}
