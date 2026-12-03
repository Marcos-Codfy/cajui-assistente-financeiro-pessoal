import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O que dá para fazer com uma dívida: passá-la para o começo da fila de
/// quitação — "uma de cada vez" — e atualizar o saldo depois de negociar.
///
/// Não há botão de pagar a parcela: ela vem da dívida e cai sozinha a cada
/// vencimento (RN-1003, RN-1030). Quem grava é o ViewModel da tela: aqui só
/// se desenha e se pergunta o valor.
class DebtActions extends StatelessWidget {
  /// Cria as ações de [debt], que ainda deve [owed].
  const new({
    required this.debt,
    required this.owed,
    required this.isFirst,
    required this.onPrioritize,
    required this.onBalance,
    super.key,
  });

  /// A dívida.
  final Debt debt;

  /// Quanto ainda se deve hoje.
  final Money owed;

  /// Se ela já é a primeira da fila.
  final bool isFirst;

  /// Passa a dívida para o começo da fila.
  final VoidCallback onPrioritize;

  /// Guarda o saldo novo que a pessoa informou.
  final ValueChanged<Money> onBalance;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (!isFirst && owed.isPositive)
        CajuiButton(
          label: 'Quitar esta primeiro',
          expand: true,
          onPressed: onPrioritize,
        ),
      // Só a dívida de saldo — conta atrasada, rotativo — se atualiza à
      // mão. A parcelada segue o calendário (RN-1030): trocá-la por um
      // saldo apagava as parcelas do mês e reescrevia o passado.
      if (debt.informedBalance != null) _update(context),
    ],
  );

  Widget _update(BuildContext context) => CajuiButton(
    label: owed.isPositive ? 'Atualizar quanto devo' : 'Mudar o saldo',
    variant: isFirst ? CajuiButtonVariant.primary : CajuiButtonVariant.ghost,
    expand: true,
    onPressed: () => unawaited(_balance(context)),
  );

  Future<void> _balance(BuildContext context) async {
    final cents = await context
        .coordinator(budgetCoordinatorProvider)
        .askAmount(
          title: debt.creditor,
          label: 'Quanto ainda devo',
          explanation:
              'Depois de negociar, ou para dizer que quitou: zero. O saldo volta '
              'a cair sozinho a cada vencimento.',
          initialCents: owed.cents,
        );
    if (cents == null) return;
    onBalance(Money.fromCents(cents));
  }
}
