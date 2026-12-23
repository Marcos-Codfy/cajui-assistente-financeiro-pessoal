import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_state.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_view_model.dart';
import 'package:cajui/src/features/debts/presentation/debts/widgets/card_debt_row.dart';
import 'package:cajui/src/features/debts/presentation/debts/widgets/debt_row.dart';
import 'package:cajui/src/features/debts/presentation/debts/widgets/debts_headline.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tudo o que ainda se deve e quando acaba: as dívidas pagas à parte, na
/// ordem em que vão ser quitadas, e as parcelas que já vêm nas faturas.
///
/// O destaque é **quando** a pessoa fica livre, e não o total (RN-540).
class DebtsPage extends ConsumerWidget {
  /// Cria a tela de dívidas.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(debtsViewModelProvider);
    return CajuiScreen(
      title: 'Minhas dívidas',
      overline: 'O que você paga em mais de um mês',
      onBack: context.back,
      // A rolagem em profundidade e a entrada de câmera (ADR-028).
      depth: true,
      cinematic: true,
      footer: state.canRegister ? _register(context) : null,
      children: switch (state) {
        DebtsEmpty() => const [_noDebtsYet],
        DebtsListed(:final overview) => [
          DebtsHeadline(overview),
          ..._mine(context, 'Minhas parcelas', overview.open),
          ..._onCards(context, ref, overview.onCards),
          ..._mine(context, 'Quitadas', overview.done),
        ],
      },
    );
  }

  static Widget _register(BuildContext context) => CajuiButton(
    label: 'Cadastrar dívida',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: () =>
        context.coordinator(debtsCoordinatorProvider).openDebtForm(),
  );

  static const _noDebtsYet = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.ipe),
    title: 'Nenhuma dívida cadastrada',
    message:
        'Dívida é só o que você paga em mais de um mês: parcelamento, carnê, '
        'conta atrasada ou rotativo do cartão. As parcelas dos seus cartões '
        'aparecem aqui sozinhas.',
  );

  static List<Widget> _mine(
    BuildContext context,
    String title,
    List<DebtProgress> debts,
  ) => [
    if (debts.isNotEmpty) CajuiSectionTitle(title),
    for (final progress in debts)
      DebtRow(
        key: ValueKey(progress.debt.id),
        progress: progress,
        onPressed: () => context
            .coordinator(debtsCoordinatorProvider)
            .openDebt(progress.debt.id),
      ),
  ];

  static List<Widget> _onCards(
    BuildContext context,
    WidgetRef ref,
    List<CardInstallmentLine> lines,
  ) => [
    if (lines.isNotEmpty) const CajuiSectionTitle('Dentro dos cartões'),
    for (final item in lines)
      CardDebtRow(
        item: item,
        onPressed: () => unawaited(_openLine(context, ref, item)),
      ),
    if (lines.isNotEmpty)
      const CajuiFieldLabel(
        'Já estão na fatura. Aqui é só para você acompanhar.',
      ),
  ];

  /// A parcela cadastrada abre para corrigir; a de uma compra lançada abre a
  /// compra, que é onde ela nasceu.
  static Future<void> _openLine(
    BuildContext context,
    WidgetRef ref,
    CardInstallmentLine item,
  ) async {
    final debtId = item.line.debtId;
    if (debtId == null) {
      await context
          .coordinator(ledgerCoordinatorProvider)
          .openEntry(item.line.entryId!);
      return;
    }
    final debt = ref.read(ledgerProvider).value?.debtOf(debtId);
    await context
        .coordinator(cardsCoordinatorProvider)
        .openInstallmentForm(item.card, editing: debt);
  }
}
