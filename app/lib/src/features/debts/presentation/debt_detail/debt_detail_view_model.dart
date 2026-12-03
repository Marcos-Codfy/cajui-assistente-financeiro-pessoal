import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/debts/application/debts_service.dart';
import 'package:cajui/src/features/debts/presentation/debt_detail/debt_detail_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel do detalhe de uma dívida (ADR-002).
///
/// O número em destaque é **o saldo nominal** (RN-510), que não depende de
/// dado que a pessoa talvez não tenha. As duas ações — passar a dívida para
/// o começo da fila e atualizar o saldo — vão para os casos de uso.
class DebtDetailViewModel extends Notifier<DebtDetailState> {
  /// Cria o ViewModel da dívida [_debtId].
  new(this._debtId);

  final String _debtId;

  @override
  DebtDetailState build() {
    final book = ref.watch(ledgerProvider).value;
    if (book == null) return const DebtDetailLoading();
    final saved = book.debtOf(_debtId);
    if (saved == null) return const DebtDetailGone();
    final today = ref.watch(todayProvider);
    // A dívida como está hoje: "já pago", o medidor e "terminar antes"
    // precisam ver as parcelas que o calendário já venceu (RN-1030).
    final debt = DebtCalendar.asOf(saved, today);
    final owed = DebtCalendar.outstandingOn(debt, today);
    final open = ref.watch(financesProvider)?.openDebtsOn(today) ?? const [];
    return DebtDetailReady(
      debt: debt,
      owed: owed,
      today: today,
      caption: _caption(debt, owed),
      meter: _meter(debt),
      canEdit: ref.watch(ledgerUplinkProvider).isPaired,
      isFirst: open.isEmpty || open.first.id == debt.id,
    );
  }

  /// Passa a dívida para o começo da fila — "uma de cada vez" —, mantendo a
  /// ordem das outras.
  Future<void> prioritize() {
    final open = _openOn(ref.read(todayProvider));
    return ref.read(planServiceProvider).orderDebts([
      _debtId,
      for (final other in open)
        if (other.id != _debtId) other.id,
    ]);
  }

  /// Guarda o saldo que o credor informou depois de negociar; zero diz que
  /// quitou. Só a dívida de saldo chega aqui: a parcelada segue o
  /// calendário (RN-1030).
  Future<void> updateBalance(Money balance) async {
    if (state case DebtDetailReady(:final debt)) {
      await ref.read(debtsServiceProvider).updateBalance(debt, balance);
    }
  }

  List<Debt> _openOn(LocalDate today) =>
      ref.read(financesProvider)?.openDebtsOn(today) ?? const [];

  /// O medidor é secundário e conta desde o começo (RN-541); só a parcelada
  /// tem começo e fim para medir.
  static double? _meter(Debt debt) =>
      debt.informedBalance == null && debt.totalInstallments > 0
      ? debt.paidInstallments / debt.totalInstallments
      : null;

  static String _caption(Debt debt, Money owed) {
    if (owed.isZero) return 'Quitada. Fica no histórico.';
    if (!debt.installmentAmount.isPositive) {
      return 'Sem parcela por mês: o saldo fica até ser negociado.';
    }
    final forecast = DateLabels.month(debt.payoffForecast);
    return 'No ritmo atual, quita em $forecast';
  }
}

/// O ViewModel do detalhe, um por dívida. Descartado ao fechar a tela.
final NotifierProviderFamily<DebtDetailViewModel, DebtDetailState, String>
debtDetailViewModelProvider = NotifierProvider.autoDispose.family(
  DebtDetailViewModel.new,
);
