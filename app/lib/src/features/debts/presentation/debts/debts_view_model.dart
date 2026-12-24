import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/debts/presentation/debts/debts_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel das dívidas (ADR-002): pergunta ao domínio como elas estão.
class DebtsViewModel extends Notifier<DebtsState> {
  @override
  DebtsState build() {
    final finances = ref.watch(financesProvider);
    final today = ref.watch(todayProvider);
    final canRegister = ref.watch(ledgerUplinkProvider).isPaired;
    final overview = finances == null
        ? null
        : DebtsOverview.of(finances, today);
    if (overview == null || overview.isEmpty) {
      return DebtsEmpty(canRegister: canRegister);
    }
    return DebtsListed(
      overview: overview,
      today: today,
      canRegister: canRegister,
    );
  }
}

/// O ViewModel da tela de dívidas. Descartado quando a tela sai.
final NotifierProvider<DebtsViewModel, DebtsState> debtsViewModelProvider =
    NotifierProvider.autoDispose(DebtsViewModel.new);
