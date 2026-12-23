import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/answer_link.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/assistant_suggestions.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_chips.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_composer.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/debts/presentation/debts_coordinator.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/receipts/presentation/capture/capture_view_model.dart';
import 'package:cajui/src/features/receipts/presentation/shared/capture_tools.dart';
import 'package:cajui/src/features/statements/presentation/shared/statement_footer.dart';
import 'package:cajui/src/features/statements/presentation/shared/statement_thread.dart';
import 'package:cajui/src/features/statements/presentation/statement_talk/statement_talk_state.dart';
import 'package:cajui/src/features/statements/presentation/statement_talk/statement_talk_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa com a Juju, a tela principal do app (sugestão 3 do dono): diga
/// o que gastou e ela lança; pergunte e ela responde com os números do mês
/// na mão (ADR-021).
///
/// No alto, o mês de relance — a sobra, ou quanto falta — e a câmera e a
/// galeria: o mais comum do dia fica a um olhar e a um toque, sem trocar de
/// aba.
class AssistantPage extends ConsumerStatefulWidget {
  /// Cria a tela do assistente.
  const new({super.key});

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final _scroll = ScrollController();

  /// O app volta para a frente: a voz é carregada de novo, porque ao ir
  /// para o fundo ela saiu da memória (BL-136).
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(jujuTalkProvider.notifier).warm(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Leva a conversa ao fim depois que o quadro é desenhado.
  ///
  /// Só depois: a altura da mensagem nova ainda não existe enquanto ela não
  /// foi medida, e rolar antes disso para no lugar errado. Ler a resposta
  /// não pode depender de a pessoa lembrar de descer a tela.
  void _followLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: CajuiDurations.base,
        curve: CajuiCurves.enter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    // Pergunta enviada, resposta chegando ou erro: em qualquer troca, a
    // conversa desce sozinha.
    ref
      ..listen(assistantProvider, (_, _) => _followLatest())
      ..listen(statementTalkProvider, (_, _) => _followLatest())
      ..listen<int?>(
        jujuTalkProvider.select((talk) => talk.speaking),
        _onSpeaking,
      );
    final state = ref.watch(assistantProvider);
    final talk = ref.watch(jujuTalkProvider);
    // Um toque em qualquer lugar da conversa cala a Juju (BL-135). Os botões
    // ganham o toque antes: o alto-falante e o "Desfazer" seguem valendo.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: talk.speaking == null
          ? null
          : ref.read(jujuTalkProvider.notifier).stop,
      child: switch (state) {
        AssistantTalking() => _talking(ref, state),
      },
    );
  }

  /// O pop do card quando a Juju começa a falar: avisa antes da voz, com
  /// o mesmo som do saldo que assenta no carrossel (06/12/2026).
  void _onSpeaking(int? before, int? now) {
    // Com a conversa por voz aberta por cima, quem toca os sons é ela.
    if (ref.exists(voiceTalkProvider)) return;
    if (before == null && now != null) {
      CajuiFeedbackScope.of(context).voiceTurn();
    }
  }

  Widget _talking(WidgetRef ref, AssistantTalking state) {
    final assistant = ref.read(assistantProvider.notifier);
    final pending = state.pending;
    final paired = ref.read(ledgerUplinkProvider).isPaired;
    final talk = ref.watch(statementTalkProvider);
    return CajuiScreen(
      title: AssistantIdentity.name,
      overline: _month(ref.watch(homeViewProvider)),
      trailing: CaptureTools(readOnly: !paired),
      controller: _scroll,
      footer: _footer(state, talk),
      children: [
        if (state.exchanges.isEmpty &&
            pending == null &&
            talk is StatementTalkIdle)
          ..._firstTalk(assistant.ask),
        ..._exchanges(state, canUndo: paired, waiting: pending != null),
        if (pending == null && talk is StatementTalkIdle)
          ..._followUps(assistant.ask, state),
        if (pending != null) ..._waiting(pending, state.partial),
        // O extrato conversa depois das trocas (RN-1100).
        if (talk is! StatementTalkIdle) const StatementThread(),
      ],
    );
  }

  /// A pergunta à espera: os três pontos até a primeira frase, e depois a
  /// resposta crescendo. É a mesma peça, no mesmo lugar da lista, que a
  /// resposta pronta: o texto continua de onde estava quando ela termina.
  List<Widget> _waiting(String question, String partial) => [
    CajuiChatBubble(question, fromUser: true),
    if (partial.isEmpty)
      const CajuiChatBubble('', thinking: true)
    else
      AssistantReplyView(
        reply: AssistantAnswered(partial),
        arriving: true,
        onUndo: ref.read(assistantProvider.notifier).undo,
      ),
  ];

  /// Com o extrato aberto, o rodapé é o dele: "Pode lançar (N)" no lugar
  /// do campo de pergunta (RN-1115).
  Widget _footer(AssistantTalking state, StatementTalkState talk) =>
      talk is StatementTalkOpen
      ? StatementFooter(talk)
      : AssistantComposer(
          onStop: state.isWaiting
              ? ref.read(assistantProvider.notifier).stop
              : null,
          onSend: ref.read(assistantProvider.notifier).ask,
          onSpoken: (question) =>
              ref.read(assistantProvider.notifier).ask(question, byVoice: true),
          onFocused: _followLatest,
          onTalk: () => unawaited(
            context.coordinator(assistantCoordinatorProvider).openVoiceTalk(),
          ),
        );

  /// As trocas da conversa; só a última, já respondida, ganha "Pode/Não".
  List<Widget> _exchanges(
    AssistantTalking state, {
    required bool canUndo,
    required bool waiting,
  }) => [
    for (final (index, (question, reply)) in state.exchanges.indexed)
      ..._exchange(
        index,
        question,
        reply,
        canUndo: canUndo,
        last: !waiting && index == state.exchanges.length - 1,
      ),
  ];

  List<Widget> _exchange(
    int index,
    String question,
    AssistantReply reply, {
    required bool canUndo,
    bool last = false,
  }) {
    final assistant = ref.read(assistantProvider.notifier);
    return [
      CajuiChatBubble(question, fromUser: true),
      AssistantReplyView(
        reply: reply,
        speaking: ref.watch(jujuTalkProvider).speaking == index,
        onListen: _listen(index, reply),
        onRetry: last ? assistant.retry : null,
        onUndo: assistant.undo,
        canUndo: canUndo,
        onQuickReply: last ? assistant.ask : null,
        onLink: (link) => switch (link) {
          AnswerLink.month =>
            context.coordinator(budgetCoordinatorProvider).openMonth(),
          AnswerLink.debts =>
            context.coordinator(debtsCoordinatorProvider).openDebts(),
        },
        onCapture: _capture(question, canUndo: canUndo),
      ),
    ];
  }

  /// "Lançar pela conferência" para o gasto dito. Só o celular tem
  /// conferência: a web é consulta (ADR-013).
  VoidCallback? _capture(String question, {required bool canUndo}) =>
      canUndo && SpokenExpense.looksLikeExpense(question)
      ? () => ref
            .read(captureProvider.notifier)
            .startText(SpokenExpense.asReceipt(question))
      : null;

  /// O alto-falante da resposta [index]: só com a voz no aparelho e só na
  /// resposta que tem texto.
  VoidCallback? _listen(int index, AssistantReply reply) {
    if (reply is! AssistantAnswered || !ref.watch(jujuTalkProvider).ready) {
      return null;
    }
    return () => ref.read(jujuTalkProvider.notifier).toggle(index, reply.text);
  }

  /// O mês de relance, com as palavras do Início: a sobra, ou quanto falta
  /// para fechar (RN-1060). Sem plano, o que já saiu no mês (RN-1050).
  static String? _month(HomeView? view) {
    if (view == null) return null;
    String brl(Money amount) => BrlFormatter.format(amount.cents);
    final budget = view.budget;
    if (!view.hasPlan) return 'Já saiu ${brl(budget.outOfPocket)} este mês';
    if (!budget.closes) {
      return 'Faltam ${brl(budget.shortfall)} para fechar o mês';
    }
    return 'Sobram ${brl(budget.result)} neste mês';
  }

  /// Três coisas para dizer: a primeira conversa não começa diante de um
  /// campo vazio, e as sugestões acompanham o mês.
  List<String> _suggestions() => AssistantSuggestions.of(
    ref.watch(financesProvider),
    ref.watch(todayProvider).budgetMonth,
    cardIds: _cardIds(),
  );

  Set<String> _cardIds() => {
    ...?ref.watch(ledgerProvider).value?.cards.map((card) => card.id),
  };

  /// O que vale perguntar depois da última resposta: acompanha o assunto da
  /// conversa e não repete o que ela já teve (24/10/2026).
  List<Widget> _followUps(ValueChanged<String> onAsk, AssistantTalking state) {
    final suggestions = AssistantSuggestions.after(
      state.exchanges,
      ref.watch(financesProvider),
      ref.watch(todayProvider).budgetMonth,
      cardIds: _cardIds(),
    );
    if (suggestions.isEmpty) return const [];
    return [AssistantChips(suggestions, onAsk: onAsk)];
  }

  List<Widget> _firstTalk(ValueChanged<String> onAsk) => [
    const CajuiEmptyState(
      title: AssistantIdentity.greeting,
      message:
          'Diga o que gastou e eu lanço. Pergunte, e eu respondo com os '
          'seus números na mão.',
    ),
    const SizedBox(height: CajuiSpacing.lg),
    AssistantChips(_suggestions(), onAsk: onAsk),
  ];
}
