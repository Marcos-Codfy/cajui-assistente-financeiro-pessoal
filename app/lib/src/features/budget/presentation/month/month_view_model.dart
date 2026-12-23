import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/month/month_state.dart';
import 'package:cajui/src/features/export/application/export_month.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do "Meu mês" (ADR-002).
///
/// Junta o mês do Início, as categorias e os vencimentos, todos já contados
/// pelo domínio, e leva o mês para planilha. A tela só desenha.
class MonthViewModel extends Notifier<MonthState> {
  @override
  MonthState build() {
    final view = ref.watch(homeViewProvider);
    final finances = ref.watch(financesProvider);
    if (view == null || finances == null) {
      return const MonthLoading();
    }
    final budget = view.budget;
    return MonthReady(
      budget: budget,
      categories: finances.categories,
      cashSubtitle: _cashSubtitle(finances.plan),
      record: view.record,
      flow: MonthFlow.of(finances, budget.month),
      previous: MonthFlow.of(finances, budget.month.previous),
      salaries: finances.salariesIn(budget.month),
      money: view.money,
      readOnly: !ref.watch(ledgerUplinkProvider).isPaired,
      bills: [
        for (final item in view.money.obligations)
          if (item.dueOn != null) item,
      ],
    );
  }

  static String _cashSubtitle(BudgetPlan plan) => plan.salaries.isEmpty
      ? 'Entradas do mês'
      : '${plan.salaries.map((salary) => salary.name).join(', ')} '
            'e extras, já recebidos ou por receber';

  /// Leva o mês para planilha (RN-1090): a garantia de que os números
  /// nunca ficam presos no app — o dono veio de uma planilha.
  Future<void> export() async {
    final current = state;
    if (current is! MonthReady) return;
    await ref.read(exportMonthProvider).call(current.budget.month);
  }
}

/// O ViewModel do "Meu mês". Descartado ao fechar a tela.
final NotifierProvider<MonthViewModel, MonthState> monthViewModelProvider =
    NotifierProvider.autoDispose(MonthViewModel.new);
