import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/presentation/screen_opener.dart';
import 'package:cajui/src/features/coach/application/heads_up_controller.dart';
import 'package:cajui/src/features/coach/application/heads_up_words.dart';
import 'package:cajui/src/features/coach/presentation/coach_coordinator.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a Juju tem a dizer antes de a pessoa perguntar (RN-1208), cada
/// aviso com o botão que resolve e o de dispensar.
class AssistantHeadsUps extends ConsumerWidget {
  /// Cria os avisos; [onAsk] faz uma pergunta na conversa.
  const new({required this.onAsk, super.key});

  /// Pergunta à Juju.
  final ValueChanged<String> onAsk;

  static const _bills = 'O que falta pagar?';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, each) in ref.watch(headsUpProvider).indexed)
          CajuiEntrance(
            key: ValueKey(each.key),
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
              child: CajuiNotice(
                intent: CajuiNoticeIntent.info,
                what: HeadsUpWords.what(each, today),
                meaning: HeadsUpWords.meaning(each, today),
                primaryAction: CajuiNoticeAction(
                  label: HeadsUpWords.action(each),
                  onPressed: () => _solve(context, each, today),
                ),
                onDismiss: () =>
                    ref.read(headsUpProvider.notifier).dismiss(each),
              ),
            ),
          ),
      ],
    );
  }

  void _solve(BuildContext context, HeadsUp headsUp, LocalDate today) {
    switch (headsUp.kind) {
      // As contas aparecem na conversa mesmo, com o "Paguei".
      case HeadsUpKind.billDue:
        onAsk(_bills);
      case HeadsUpKind.cardCloses:
        final statement = ScreenPiece(AppScreen.statement, itemId: headsUp.id);
        unawaited(ScreenOpener.open(context, statement));
      case HeadsUpKind.billRose:
        final coach = context.coordinator(coachCoordinatorProvider);
        unawaited(coach.openMonthReport(today.budgetMonth));
    }
  }
}
