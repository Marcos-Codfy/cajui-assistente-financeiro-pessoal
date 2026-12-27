import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/answer_link.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/forms/proposal_answers.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:cajui/src/features/receipts/presentation/capture/capture_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uma troca da conversa: o que a pessoa disse e o que voltou, com tudo o que
/// a resposta oferece. Só a última ganha respostas de um toque e fichas.
class AssistantExchange extends ConsumerWidget {
  /// Cria a troca de número [index].
  const new({
    required this.index,
    required this.question,
    required this.reply,
    required this.canWrite,
    required this.isLast,
    super.key,
  });

  /// O lugar dela na conversa.
  final int index;

  /// O que a pessoa disse.
  final String question;

  /// O que voltou.
  final AssistantReply reply;

  /// Se este aparelho grava: a web só consulta (ADR-013).
  final bool canWrite;

  /// Se é a última, já respondida.
  final bool isLast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assistant = ref.read(assistantProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiChatBubble(question, fromUser: true),
        AssistantReplyView(
          reply: reply,
          speaking: ref.watch(jujuTalkProvider).speaking == index,
          onListen: _listen(ref),
          onRetry: isLast ? assistant.retry : null,
          onUndo: assistant.undo,
          canUndo: canWrite,
          onQuickReply: isLast ? assistant.ask : null,
          answers: isLast ? _answers(context, assistant) : null,
          onLink: (link) => switch (link) {
            AnswerLink.month =>
              context.coordinator(budgetCoordinatorProvider).openMonth(),
            AnswerLink.debts =>
              context.coordinator(debtsCoordinatorProvider).openDebts(),
          },
          onCapture: _capture(ref),
        ),
        // O cartão da resposta não encosta na próxima fala.
        const SizedBox(height: CajuiSpacing.sm),
      ],
    );
  }

  /// Os toques nas fichas desta resposta. O som do guardado só toca depois
  /// de gravado.
  ProposalAnswers? _answers(BuildContext context, AssistantViewModel chat) {
    final answered = reply;
    if (answered is! AssistantAnswered) return null;
    final feedback = CajuiFeedbackScope.of(context);
    return ProposalAnswers(
      busyId: answered.busyId,
      onFill: (id, values) => unawaited(chat.fill(index, id, values)),
      onSettle: (id, answer) => unawaited(
        chat.settle(index, id, answer).then((hasWritten) {
          if (hasWritten) feedback.saved();
        }),
      ),
    );
  }

  /// "Lançar pela conferência" para o gasto dito. Só o celular tem
  /// conferência.
  VoidCallback? _capture(WidgetRef ref) =>
      canWrite && SpokenExpense.looksLikeExpense(question)
      ? () => ref
            .read(captureProvider.notifier)
            .startText(SpokenExpense.asReceipt(question))
      : null;

  /// O alto-falante: só com a voz no aparelho e só na resposta que tem texto.
  VoidCallback? _listen(WidgetRef ref) {
    final answered = reply;
    if (answered is! AssistantAnswered || !ref.watch(jujuTalkProvider).ready) {
      return null;
    }
    return () =>
        ref.read(jujuTalkProvider.notifier).toggle(index, answered.text);
  }
}
