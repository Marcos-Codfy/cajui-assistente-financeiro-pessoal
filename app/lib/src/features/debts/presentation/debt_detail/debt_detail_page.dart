import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_state.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_view_model.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/widgets/debt_actions.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/widgets/debt_payoff_section.dart';
import 'package:cajui/src/features/debts/presentation/shared/debt_kind_label.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uma dívida por inteiro: onde ela está, quando termina e o que dá para
/// fazer com ela.
///
/// O número em destaque é **o saldo nominal** — a soma das parcelas que
/// faltam (RN-510) —, porque não depende de dado que a pessoa talvez não
/// tenha. O valor para quitar hoje, quando existe, aparece à parte, com a
/// data em que o credor informou (RN-511).
class DebtDetailPage extends ConsumerWidget {
  /// Cria a tela da dívida [debtId].
  const new({required this.debtId, super.key});

  /// A dívida à vista.
  final String debtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = debtDetailViewModelProvider(debtId);
    return switch (ref.watch(provider)) {
      DebtDetailLoading() => const LoadingPage(title: 'Dívida'),
      // Apagada: não há mais o que mostrar, e a tela já está fechando.
      DebtDetailGone() => const SizedBox.shrink(),
      final DebtDetailReady state => CajuiScreen(
        title: state.debt.creditor,
        onBack: context.back,
        footer: _actions(ref.read(provider.notifier), state),
        children: [
          _owedCard(state),
          const CajuiSectionTitle('Como está'),
          ..._facts(state.debt),
          ...DebtPayoffSection.of(state.debt, today: state.today),
        ],
      ),
    };
  }

  /// A consulta pela web não grava: sem botão que gire para sempre.
  static Widget _actions(DebtDetailViewModel model, DebtDetailReady state) {
    if (!state.canEdit) return const SizedBox();
    return DebtActions(
      debt: state.debt,
      owed: state.owed,
      isFirst: state.isFirst,
      onPrioritize: () => unawaited(model.prioritize()),
      onBalance: (balance) => unawaited(model.updateBalance(balance)),
    );
  }

  static Widget _owedCard(DebtDetailReady state) => CajuiStatCard(
    label: 'Ainda devo',
    cents: state.owed.cents,
    large: true,
    caption: state.caption,
    meter: state.meter,
  );

  static List<Widget> _facts(Debt debt) => [
    CajuiListRow(
      title: 'Por mês',
      subtitle: 'vence dia ${debt.dueDay} · ${DebtKindLabel.of(debt.kind)}',
      trailing: CajuiAmountText(debt.installmentAmount.cents),
    ),
    if (debt.informedBalance == null)
      CajuiListRow(
        title: 'Já pago',
        subtitle:
            '${debt.paidInstallments} de ${debt.totalInstallments} parcelas',
        trailing: CajuiAmountText(debt.paidSoFar.cents),
      ),
    if (debt.note case final note?)
      CajuiListRow(title: 'Observação', subtitle: note),
  ];
}
