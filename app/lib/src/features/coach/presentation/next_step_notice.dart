import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:cajui/src/features/coach/presentation/coach_coordinator.dart';
import 'package:cajui/src/features/money/presentation/money_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// A próxima atitude em forma de aviso, com o botão que leva até ela
/// (RN-1151). A mesma no Painel e no relatório.
abstract final class NextStepNotice {
  /// O aviso de [step]; nulo quando nada pede atenção.
  static Widget? of(BuildContext context, NextStep step) {
    final title = CoachWords.stepTitle(step);
    if (title == null || _isOnNextBill(step.kind)) return null;
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: title,
      meaning: CoachWords.stepReason(step),
      primaryAction: CajuiNoticeAction(
        label: CoachWords.stepAction(step),
        onPressed: () => unawaited(_open(context, step.kind)),
      ),
    );
  }

  /// A conta a pagar já aparece logo abaixo do saldo, com o "Paguei": o aviso
  /// diria o mesmo duas vezes e empurraria os números para baixo.
  static bool _isOnNextBill(NextStepKind kind) =>
      kind == NextStepKind.payLate || kind == NextStepKind.payNext;

  static Future<void> _open(BuildContext context, NextStepKind kind) {
    final coach = context.coordinator(coachCoordinatorProvider);
    return switch (kind) {
      NextStepKind.payLate ||
      NextStepKind.payNext ||
      NextStepKind.confirmPayment ||
      NextStepKind.coverShortfall ||
      NextStepKind.informBalance =>
        context.coordinator(moneyCoordinatorProvider).openMoney(),
      NextStepKind.reviewAgreement => coach.openNotes(),
      NextStepKind.watchCategory => coach.openReport(),
      NextStepKind.saveForGoal || NextStepKind.carryOn => coach.openGoals(),
    };
  }
}
