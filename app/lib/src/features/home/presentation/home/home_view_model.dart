import 'dart:async';

import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/plan_service.dart';
import 'package:cajui/src/features/export/application/export_month.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/home/application/setup_steps.dart';
import 'package:cajui/src/features/home/presentation/home/home_state.dart';
import 'package:cajui/src/features/home_widget/application/home_widget_providers.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/sync_now.dart';
import 'package:cajui/src/features/ledger/application/sync_status_controller.dart';
import 'package:cajui/src/features/receipts/application/receipt_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do Início (ADR-002): o estado sai do livro, da lista "Para
/// conferir", do que falta configurar e da conversa com o servidor; as ações
/// vão para os casos de uso. A tela só desenha.
class HomeViewModel extends Notifier<HomeState> {
  @override
  HomeState build() {
    final view = ref.watch(homeViewProvider);
    final book = ref.watch(ledgerProvider).value;
    if (view == null || book == null) return const HomeLoading();
    final readOnly = !ref.watch(ledgerUplinkProvider).isPaired;
    if (readOnly && !view.hasPlan && book.entries.isEmpty) {
      return const HomeFirstUse();
    }
    // A consulta pela web não sincroniza nem se configura: nem o selo nem
    // os primeiros passos são lidos lá.
    return HomeReady(
      view,
      readOnly: readOnly,
      pendingCaptures: ref.watch(pendingCapturesProvider).value?.length ?? 0,
      setupSteps: readOnly
          ? const []
          : ref.watch(setupStepsProvider).value ?? const [],
      sync: readOnly
          ? null
          : (
              status: ref.watch(syncStatusProvider),
              now: ref.read(clockProvider).now(),
            ),
    );
  }

  /// Puxar o Início para baixo, ou tocar no selo, força a sincronização
  /// (16/10/2026).
  Future<bool> refresh() => ref.read(syncNowProvider)();

  /// O toque no selo: sincroniza sem esperar, como o puxar para atualizar.
  void syncNow() => unawaited(refresh());

  /// A consulta vazia pede de novo o que o servidor tem, **sem perder a
  /// chave**, que fica no navegador.
  void reload() => ref.invalidate(ledgerProvider);

  /// A planilha do mês à vista.
  Future<void> exportMonth(BudgetMonth month) =>
      ref.read(exportMonthProvider).call(month);

  /// Usa o que a pessoa já gastou como as contas do mês (RN-1050): as linhas
  /// da sugestão trocam as do plano, e o resto do plano fica.
  Future<void> acceptSuggestion(PlanSuggestion suggestion) {
    final plan = ref.read(financesProvider)?.plan ?? BudgetPlan.empty;
    return ref
        .read(planServiceProvider)
        .define(plan.copyWith(lines: suggestion.lines));
  }

  /// "Agora não": o cartão some e não volta; o que falta continua nos
  /// Ajustes (27/11/2026).
  Future<void> dismissSetup() async {
    await ref
        .read(preferencesStoreProvider)
        .update((current) => current.copyWith(setupDismissed: true));
    if (ref.mounted) ref.invalidate(setupStepsProvider);
  }

  /// Pede ao aparelho para pôr o widget na tela inicial.
  Future<void> pinWidget() => ref.read(homeScreenProvider).pin();

  /// Na volta de um passo, confere de novo o que falta.
  void recheckSetup() {
    if (ref.mounted) ref.invalidate(setupStepsProvider);
  }
}

/// O ViewModel do Início. Descartado quando ninguém o observa.
final NotifierProvider<HomeViewModel, HomeState> homeViewModelProvider =
    NotifierProvider.autoDispose(HomeViewModel.new);
