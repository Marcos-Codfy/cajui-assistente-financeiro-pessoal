import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/budget/presentation/my_bills/my_bills_state.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel de "Minhas contas" (ADR-002).
///
/// Junta o plano, as dívidas abertas e o modo consulta, e grava o vale que
/// entra por mês. Cada mudança é salva na hora: não há botão de salvar para
/// esquecer. Abrir as outras telas é com o coordinator, pela tela.
class MyBillsViewModel extends Notifier<MyBillsState> {
  @override
  MyBillsState build() {
    final finances = ref.watch(financesProvider);
    if (finances == null) return const MyBillsLoading();
    final plan = finances.plan;
    return MyBillsReady(
      plan: plan,
      categories: finances.categories,
      debts: finances.openDebtsOn(ref.watch(todayProvider)),
      readOnly: !ref.watch(ledgerUplinkProvider).isPaired,
      titheTitle: plan.titheBasisPoints == 0
          ? 'Não pago dízimo'
          : '${TitheViewModel.labelOf(plan.titheBasisPoints)} da renda em '
                'dinheiro',
    );
  }

  /// Grava [cents] como o vale que entra por mês. O plano é relido na hora
  /// de gravar: o outro aparelho pode ter salvo o plano enquanto a tela de
  /// valor estava aberta.
  Future<void> setVoucher(int cents) => ref
      .read(planServiceProvider)
      .change((plan) => plan.copyWith(voucher: Money.fromCents(cents)));
}

/// O ViewModel de "Minhas contas". Descartado ao fechar a tela.
final NotifierProvider<MyBillsViewModel, MyBillsState>
myBillsViewModelProvider = NotifierProvider.autoDispose(MyBillsViewModel.new);
