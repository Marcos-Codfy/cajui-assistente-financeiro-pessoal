import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_state.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_view_model.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/widgets/debt_actions.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/widgets/debt_payoff_section.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:cajui/src/features/debts/presentation/shared/debt_kind_label.dart';
import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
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
        overline: DebtKindLabel.of(state.debt.kind),
        onBack: context.back,
        trailing: state.canEdit ? _edit(context, state) : null,
        footer: _actions(ref.read(provider.notifier), state),
        children: [
          if (state.progress.isCountable) _ring(state.progress),
          _owedCard(state),
          if (state.bill case final bill?) ...[
            CajuiSectionTitle('Parcela de ${DateLabels.month(bill.month)}'),
            BillTile(bill),
          ],
          ..._facts(state.debt),
          ?_whatComesBack(state),
          ...DebtPayoffSection.of(state.debt, today: state.today),
        ],
      ),
    };
  }

  static Widget _edit(BuildContext context, DebtDetailReady state) =>
      CajuiIconButton(
        icon: CajuiIconData.pencil,
        semanticLabel: 'Corrigir dívida',
        onPressed: () => unawaited(_openForm(context, state)),
      );

  static Future<void> _openForm(
    BuildContext context,
    DebtDetailReady state,
  ) async {
    final removed = await context
        .coordinator(debtsCoordinatorProvider)
        .openDebtForm(editing: state.progress);
    if (removed && context.mounted) context.back();
  }

  static Widget _ring(DebtProgress progress) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.lg),
    child: Center(
      child: CajuiProgressRing(
        done: progress.paid,
        total: progress.debt.totalInstallments,
        semanticLabel:
            '${progress.paid} de ${progress.debt.totalInstallments} parcelas '
            'pagas',
      ),
    ),
  );

  static Widget? _actions(DebtDetailViewModel model, DebtDetailReady state) {
    final hasAction =
        state.debt.informedBalance != null ||
        (!state.isFirst && state.owed.isPositive);
    if (!state.canEdit || !hasAction) return null;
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
  );

  static List<Widget> _facts(Debt debt) => [
    const CajuiSectionTitle('Como está'),
    CajuiListRow(
      title: 'Por mês',
      subtitle: 'vence dia ${debt.dueDay}',
      trailing: CajuiAmountText(debt.installmentAmount.cents),
    ),
    if (debt.note case final note?)
      CajuiListRow(title: 'Observação', subtitle: note),
  ];

  /// O que volta para o bolso quando ela acabar: só na reta final, quando a
  /// notícia está perto.
  static Widget? _whatComesBack(DebtDetailReady state) {
    final progress = state.progress;
    if (!progress.isEndingSoon) return null;
    final perMonth = BrlFormatter.format(progress.debt.installmentAmount.cents);
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.lg),
      child: CajuiNotice(
        intent: CajuiNoticeIntent.positive,
        what: 'Quando acabar, voltam $perMonth por mês.',
        meaning: progress.installmentsLeft == 1
            ? 'Falta só 1 parcela.'
            : 'Faltam só ${progress.installmentsLeft} parcelas.',
      ),
    );
  }
}
