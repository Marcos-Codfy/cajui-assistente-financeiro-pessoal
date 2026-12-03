import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da lista de dívidas (ADR-002).
///
/// Só o que atravessa mais de um mês é dívida. A ordem da fila e o total
/// são do domínio; o total nunca é o número em destaque (RN-540). Os toques
/// da tela só abrem outras telas, pelo coordinator.
class DebtsViewModel extends Notifier<DebtsState> {
  @override
  DebtsState build() {
    final finances = ref.watch(financesProvider);
    final today = ref.watch(todayProvider);
    final canRegister = ref.watch(ledgerUplinkProvider).isPaired;
    final owed = finances?.owedOn(today);
    final total = owed != null && owed.isPositive ? owed : null;
    final debts = finances?.debts ?? const <Debt>[];
    if (debts.isEmpty) return DebtsEmpty(canRegister: canRegister, owed: total);
    final open = finances?.openDebtsOn(today) ?? const <Debt>[];
    DebtLine line(Debt debt, {int? position}) => (
      debt: debt,
      owed: DebtCalendar.outstandingOn(debt, today),
      position: position,
    );
    return DebtsListed(
      canRegister: canRegister,
      owed: total,
      open: [
        for (final (index, debt) in open.indexed)
          line(debt, position: index + 1),
      ],
      paidOff: [
        for (final debt in debts)
          if (!open.contains(debt)) line(debt),
      ],
    );
  }
}

/// O ViewModel da lista de dívidas. Descartado ao fechar a tela.
final NotifierProvider<DebtsViewModel, DebtsState> debtsViewModelProvider =
    NotifierProvider.autoDispose(DebtsViewModel.new);
