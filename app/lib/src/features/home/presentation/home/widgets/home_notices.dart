import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/coach/presentation/next_step_notice.dart';
import 'package:cajui/src/features/home/presentation/home/home_state.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Os avisos do Painel, do que mais espera a pessoa ao que pode esperar:
/// comprovante para conferir, a sugestão de contas depois de um mês sem
/// plano (RN-1050) e a próxima atitude (RN-1151).
///
/// Ficam atrás do sino, e não antes dos números: no alto da tela, o aviso
/// empurrava o saldo para baixo (dono, 28/12/2026).
abstract final class HomeNotices {
  /// Os avisos de [state]. [leave] fecha o painel deles, e roda antes de
  /// cada botão; [onAccept] usa a sugestão de contas.
  static List<Widget> of(
    BuildContext context,
    HomeReady state, {
    required VoidCallback leave,
    required ValueChanged<PlanSuggestion> onAccept,
  }) {
    final suggestion = state.view.suggestion;
    return [
      if (state.pendingCaptures > 0) _waiting(context, state, leave),
      if (!state.readOnly && suggestion != null)
        _suggest(context, suggestion, leave, onAccept),
      ?NextStepNotice.of(context, state.view.nextStep, leave: leave),
    ];
  }

  static Widget _waiting(
    BuildContext context,
    HomeReady state,
    VoidCallback leave,
  ) {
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
              onPressed: () {
                leave();
                unawaited(
                  context.coordinator(ledgerCoordinatorProvider).openEntries(),
                );
              },
            ),
    );
  }

  static Widget _suggest(
    BuildContext context,
    PlanSuggestion suggestion,
    VoidCallback leave,
    ValueChanged<PlanSuggestion> onAccept,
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
        onPressed: () {
          leave();
          onAccept(suggestion);
        },
      ),
      secondaryAction: _seeBills(context, leave),
    );
  }

  static CajuiNoticeAction _seeBills(
    BuildContext context,
    VoidCallback leave,
  ) => CajuiNoticeAction(
    label: 'Ver minhas contas',
    onPressed: () {
      leave();
      unawaited(context.coordinator(budgetCoordinatorProvider).openMyBills());
    },
  );
}
