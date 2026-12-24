import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/cards/application/statement_view.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// O ViewModel da fatura de um cartão (ADR-002). A fatura é sempre calculada
/// das compras (RN-330); pagar passa pela mesma linha das outras contas.
class StatementViewModel extends Notifier<StatementState> {
  /// Cria o ViewModel da fatura de um cartão.
  new(this._card);

  final CreditCard _card;

  @override
  StatementState build() {
    final book = ref.watch(ledgerProvider).value;
    final finances = ref.watch(financesProvider);
    if (book == null || finances == null) return StatementLoading(_card.name);
    final today = ref.watch(todayProvider);
    // O cartão alterado aparece como ficou, sem reabrir a fatura.
    final card = book.cardOf(_card.id) ?? _card;
    final [closed, next] = StatementView.current(book, card, today);
    return StatementReady(
      card: card,
      limit: StatementView.limitOf(book, card, today),
      closed: _partOf(closed, finances),
      next: _partOf(next, finances),
      ahead: CardCommitment.ahead(
        card,
        finances: finances,
        from: next.cycle.dueMonth,
      ),
      canEdit: ref.watch(ledgerUplinkProvider).isPaired,
    );
  }

  StatementPart _partOf(StatementView view, Finances finances) => (
    view: view,
    outlook: CardStatementOutlook.of(view.cycle, finances: finances),
    bill: StatementObligations.of(
      finances,
      view.cycle.dueMonth,
    ).where((item) => item.id == _card.id).firstOrNull,
  );
}

/// O ViewModel da fatura de cada cartão. Descartado quando a tela sai.
final NotifierProviderFamily<StatementViewModel, StatementState, CreditCard>
statementViewModelProvider = NotifierProvider.autoDispose.family(
  StatementViewModel.new,
);
