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
  /// O aviso de [step]; nulo quando nada pede atenção. Dentro de um painel,
  /// [leave] o fecha antes de o botão abrir a tela.
  static Widget? of(
    BuildContext context,
    NextStep step, {
    VoidCallback? leave,
  }) {
    final title = CoachWords.stepTitle(step);
    if (title == null || !CoachWords.hasNotice(step)) return null;
    return CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: title,
      meaning: CoachWords.stepReason(step),
      primaryAction: CajuiNoticeAction(
        label: CoachWords.stepAction(step),
        onPressed: () {
          leave?.call();
          unawaited(_open(context, step.kind));
        },
      ),
    );
  }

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
