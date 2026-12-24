import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/cards/presentation/cards_coordinator.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que tem na fatura: assinaturas que ainda vão cair, parcelas e compras.
/// Tocar numa linha abre onde ela se corrige.
class StatementGroups extends ConsumerWidget {
  /// Cria os grupos da fatura [part] do [card].
  const new({required this.part, required this.card, super.key});

  /// A fatura.
  final StatementPart part;

  /// O cartão dela.
  final CreditCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outlook = part.outlook;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (outlook.installments.isNotEmpty)
          _title('Parcelas', outlook.installmentsTotal),
        for (final line in outlook.installments)
          _row(context, ref, line, 'parcela ${line.number} de ${line.total}'),
        if (outlook.purchases.isNotEmpty)
          _title('Compras', outlook.purchasesTotal),
        for (final line in outlook.purchases)
          _row(context, ref, line, DateLabels.dayMonth(line.on!)),
        if (outlook.upcoming.isNotEmpty)
          _title('Assinaturas que ainda vão cair', outlook.upcomingTotal),
        for (final line in outlook.upcoming)
          CajuiListRow(
            title: line.name,
            subtitle: 'previsto, ainda não cobrado',
            trailing: CajuiAmountText(line.amount.cents),
          ),
      ],
    );
  }

  static Widget _title(String name, Money total) =>
      CajuiSectionTitle('$name · ${BrlFormatter.format(total.cents)}');

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    CardStatementLine line,
    String subtitle,
  ) => CajuiListRow(
    title: line.name,
    subtitle: subtitle,
    trailing: CajuiAmountText(line.amount.cents),
    semanticLabel: '${line.name}, $subtitle, abrir',
    onPressed: () => unawaited(_open(context, ref, line)),
  );

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    CardStatementLine line,
  ) async {
    final debtId = line.debtId;
    if (debtId == null) {
      await context
          .coordinator(ledgerCoordinatorProvider)
          .openEntry(line.entryId!);
      return;
    }
    await context
        .coordinator(cardsCoordinatorProvider)
        .openInstallmentForm(
          card,
          editing: ref.read(ledgerProvider).value?.debtOf(debtId),
        );
  }
}
