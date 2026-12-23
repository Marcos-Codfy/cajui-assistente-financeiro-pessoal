import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_view_model.dart';
import 'package:cajui/src/features/cards/presentation/statement/widgets/bank_check.dart';
import 'package:cajui/src/features/cards/presentation/statement/widgets/commitment_chart.dart';
import 'package:cajui/src/features/cards/presentation/statement/widgets/statement_groups.dart';
import 'package:cajui/src/features/money/presentation/bill/bill_tile.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um cartão por dentro: a fatura que já fechou, com "Paguei"; a próxima, em
/// grupos; e quanto das seguintes já está comprometido.
class StatementPage extends ConsumerWidget {
  /// Cria a tela do [card].
  const new({required this.card, super.key});

  /// O cartão.
  final CreditCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(statementViewModelProvider(card))) {
        StatementLoading(:final title) => LoadingPage(title: title),
        final StatementReady state => CajuiScreen(
          title: state.card.name,
          overline:
              'fecha dia ${state.card.closingDay} · '
              'vence dia ${state.card.dueDay}',
          onBack: context.back,
          trailing: state.canEdit ? _edit(context, state.card) : null,
          children: [
            if (state.nothingYet) _noPurchasesYet,
            ..._closed(context, state),
            if (!state.nothingYet) ..._next(context, state),
            if (state.canEdit) _include(context, state.card),
            if (state.hasCommitment) ...[
              const CajuiSectionTitle('O que já está comprometido'),
              CommitmentChart(state.ahead),
            ],
            if (state.limit case final limit?) ...[
              const SizedBox(height: CajuiSpacing.section),
              _limitCard(limit),
            ],
          ],
        ),
      };

  static Widget _edit(BuildContext context, CreditCard card) => CajuiIconButton(
    icon: CajuiIconData.pencil,
    semanticLabel: 'Editar cartão',
    onPressed: () => unawaited(_openForm(context, card)),
  );

  static Future<void> _openForm(BuildContext context, CreditCard card) async {
    final removed = await context
        .coordinator(cardsCoordinatorProvider)
        .openCardForm(card: card);
    if (removed && context.mounted) context.back();
  }

  static List<Widget> _closed(BuildContext context, StatementReady state) {
    final bill = state.closed.bill;
    if (bill == null) return const [];
    return [
      CajuiSectionTitle('Fatura de ${DateLabels.month(bill.month)}'),
      BillTile(bill),
      CajuiDisclosure(
        title: 'Ver o que tem nela',
        children: [StatementGroups(part: state.closed, card: state.card)],
      ),
      BankCheck(statement: state.closed.view.statement),
    ];
  }

  static List<Widget> _next(BuildContext context, StatementReady state) {
    final cycle = state.next.view.cycle;
    final upcoming = state.next.outlook.upcomingTotal;
    return [
      const CajuiSectionTitle('Próxima fatura'),
      CajuiStatCard(
        label: 'Até agora',
        cents: state.next.view.statement.total.cents,
        large: true,
        caption: [
          _datesOf(cycle),
          if (upcoming.isPositive)
            'ainda devem cair ${BrlFormatter.format(upcoming.cents)}',
        ].join('. '),
      ),
      StatementGroups(part: state.next, card: state.card),
    ];
  }

  static String _datesOf(StatementCycle cycle) =>
      'fecha em ${DateLabels.long(cycle.closesOn)}, vence em '
      '${DateLabels.long(cycle.dueOn)}';

  static Widget _include(BuildContext context, CreditCard card) => Padding(
    padding: const EdgeInsets.only(top: CajuiSpacing.md),
    child: CajuiButton(
      label: 'Incluir parcela',
      icon: CajuiIconData.plus,
      variant: CajuiButtonVariant.secondary,
      expand: true,
      onPressed: () => context
          .coordinator(cardsCoordinatorProvider)
          .openInstallmentForm(card),
    ),
  );

  static Widget _limitCard(CardLimitUsage usage) {
    final limit = BrlFormatter.format(usage.limit.cents);
    final taken = BrlFormatter.format(usage.taken.cents);
    final over = BrlFormatter.format(usage.exceeded.cents);
    return CajuiStatCard(
      label: 'Limite livre',
      cents: usage.available.cents,
      meter: usage.fraction,
      caption: usage.exceeded.isPositive
          ? 'O tomado passou $over do limite de $limit. Conta as faturas '
                'em aberto e as parcelas por vencer.'
          : '$taken tomados de $limit: faturas em aberto e parcelas por '
                'vencer.',
    );
  }

  static const _noPurchasesYet = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.cashew),
    title: 'Nenhuma compra neste cartão',
    message:
        'Lance uma compra e escolha este cartão, ou inclua uma parcela que '
        'já vinha de antes. A fatura aparece aqui, calculada.',
  );
}
