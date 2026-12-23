import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/coach/presentation/next_step_notice.dart';
import 'package:cajui/src/features/home/presentation/home/home_state.dart';
import 'package:cajui/src/features/home/presentation/home/home_view_model.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_actions.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_cards.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_links.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_next_bill.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_setup_card.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/month_celebration.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/sync_badge.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/web_empty_view.dart';
import 'package:cajui/src/features/home_widget/presentation/widget_arrival.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:cajui/src/features/money/presentation/money_coordinator.dart';
import 'package:cajui/src/features/receipts/presentation/shared/capture_tools.dart';
import 'package:cajui/src/features/settings/presentation/settings_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O Painel: o mês da planilha de relance e as portas para o resto.
///
/// Responde primeiro quanto há de saldo e qual é a próxima conta. Um aviso
/// por vez, e só quando há o que fazer.
class HomePage extends ConsumerWidget {
  /// Cria o Início.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    final model = ref.read(homeViewModelProvider.notifier);
    return switch (state) {
      HomeLoading() => const CajuiScreen(
        title: 'Painel',
        children: [
          CajuiSkeleton(height: 148),
          SizedBox(height: CajuiSpacing.lg),
          CajuiSkeleton(height: 112),
        ],
      ),
      // Os ajustes também aqui: é por eles que a consulta sai (ADR-027), e
      // a web de quem começou do zero passa a primeira visita nesta tela.
      HomeFirstUse() => CajuiScreen(
        title: 'Painel',
        trailing: _tools(context, readOnly: true),
        children: [WebEmptyView(onReload: model.reload)],
      ),
      // Do topo, puxar para baixo força a sincronização (16/10/2026).
      HomeReady() => CajuiPullToRefresh(
        onRefresh: model.refresh,
        child: _ready(context, ref, model, state),
      ),
    };
  }

  /// Os números do mês. Tocar no número do widget os traz atravessando o
  /// vidro.
  Widget _cards(
    BuildContext context,
    WidgetRef ref,
    HomeReady state, {
    required bool visible,
  }) => CajuiGlassArrival(
    arrival: ref.watch(widgetArrivalProvider),
    child: HomeCards.of(
      state.view,
      party: _party(ref, state, visible: visible),
      onBills: () => context.coordinator(moneyCoordinatorProvider).openMoney(),
      onMonth: ({required statement}) => context
          .coordinator(budgetCoordinatorProvider)
          .openMonth(statement: statement),
    ),
  );

  Widget _ready(
    BuildContext context,
    WidgetRef ref,
    HomeViewModel model,
    HomeReady state,
  ) {
    final month = DateLabels.month(state.view.budget.month).split(' ').first;
    // A rolagem em profundidade e o travelling de câmera na entrada (pedido
    // do dono: "3d scrolling com animações cinematográficas"). A chave é o
    // mês: a entrada roda de novo quando ele vira, e não a cada lançamento.
    return CajuiScreen(
      title: month[0].toUpperCase() + month.substring(1),
      trailing: _tools(context, readOnly: state.readOnly),
      footer: state.readOnly ? null : const HomeActions(),
      depth: true,
      cinematic: true,
      replayKey: state.view.budget.month,
      children: _children(context, ref, model, state),
    );
  }

  List<Widget> _children(
    BuildContext context,
    WidgetRef ref,
    HomeViewModel model,
    HomeReady state,
  ) {
    final month = state.view.budget.month;
    // O Início fica montado por baixo da conversa e das telas abertas por
    // cima: só à vista ele faz festa.
    final visible = TickerMode.valuesOf(context).enabled;
    return [
      if (state.sync case final sync?)
        SyncBadge(status: sync.status, now: sync.now, onSync: model.syncNow),
      ..._notice(context, model, state),
      _cards(context, ref, state, visible: visible),
      const SizedBox(height: CajuiSpacing.lg),
      HomeNextBill(
        money: state.view.money,
        onAll: () => context.coordinator(moneyCoordinatorProvider).openMoney(),
      ),
      if (!state.readOnly) _setup(model, state),
      ...HomeLinks.of(
        context,
        state.view,
        export: () => unawaited(model.exportMonth(month)),
      ),
    ];
  }

  /// "Primeiros passos": os passos vêm do estado, as ações do ViewModel.
  static Widget _setup(HomeViewModel model, HomeReady state) => HomeSetupCard(
    steps: state.setupSteps,
    onDismiss: model.dismissSetup,
    onPinWidget: model.pinWidget,
    onReturn: model.recheckSetup,
  );

  /// Se o mês com tudo pago está em festa; a primeira vez é anotada, para não
  /// repetir na próxima abertura (escolha 5 do dono).
  static bool _party(WidgetRef ref, HomeReady state, {required bool visible}) {
    final month = state.view.budget.month;
    final celebration = ref.watch(monthCelebrationProvider);
    final money = state.view.money;
    final party =
        money.open.isEmpty &&
        money.paid.isNotEmpty &&
        celebration.party(month, visible: visible);
    if (party) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => celebration.mark(month),
      );
    }
    return party;
  }

  /// A câmera e a galeria no alto — fotografar ou escolher um comprovante é
  /// o caminho mais comum de um lançamento — e os ajustes.
  Widget _tools(BuildContext context, {required bool readOnly}) => CaptureTools(
    readOnly: readOnly,
    extra: [
      CajuiIconButton(
        icon: CajuiIconData.gear,
        semanticLabel: 'Ajustes',
        caption: 'Ajustes',
        onPressed: () =>
            context.coordinator(settingsCoordinatorProvider).openSettings(),
      ),
    ],
  );

  /// O aviso que vem antes dos números — um só: comprovante esperando, ou a
  /// sugestão de contas depois de um mês sem plano (RN-1050) ou a próxima
  /// atitude (RN-1151).
  List<Widget> _notice(
    BuildContext context,
    HomeViewModel model,
    HomeReady state,
  ) {
    final suggestion = state.view.suggestion;
    final notice = switch (state) {
      HomeReady(pendingCaptures: > 0) => _waiting(context, state),
      HomeReady(readOnly: false) when suggestion != null => _suggest(
        context,
        model,
        suggestion,
      ),
      _ => NextStepNotice.of(context, state.view.nextStep),
    };
    if (notice == null) return const [];
    return [notice, const SizedBox(height: CajuiSpacing.lg)];
  }

  Widget _waiting(BuildContext context, HomeReady state) {
    final pending = state.pendingCaptures;
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: pending == 1
          ? '1 comprovante esperando conferência.'
          : '$pending comprovantes esperando conferência.',
      meaning: 'Só entra nos números depois que você confirmar.',
      primaryAction: state.readOnly
          ? null
          : CajuiNoticeAction(
              label: 'Conferir agora',
              onPressed: () =>
                  context.coordinator(ledgerCoordinatorProvider).openEntries(),
            ),
    );
  }

  Widget _suggest(
    BuildContext context,
    HomeViewModel model,
    PlanSuggestion suggestion,
  ) {
    final first = suggestion.lines.first;
    final amount = BrlFormatter.format(first.amount.cents);
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: 'Você gasta uns $amount por mês em ${first.name}.',
      meaning:
          'Dá para usar o que você já gastou como suas contas do mês: '
          '${suggestion.lines.length} linhas, e você ajusta depois.',
      primaryAction: CajuiNoticeAction(
        label: 'Usar como minhas contas',
        onPressed: () => unawaited(model.acceptSuggestion(suggestion)),
      ),
      secondaryAction: CajuiNoticeAction(
        label: 'Ver minhas contas',
        onPressed: () =>
            context.coordinator(budgetCoordinatorProvider).openMyBills(),
      ),
    );
  }
}
