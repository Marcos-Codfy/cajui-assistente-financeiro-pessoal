import 'dart:async';

import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_context.dart';
import 'package:server/src/assistant/assistant_prompt.dart';
import 'package:server/src/assistant/assistant_tools.dart';
import 'package:server/src/assistant/spoken_gate.dart';

/// O que acompanha uma pergunta pelo laço inteiro: o mês, as ferramentas,
/// os valores que a resposta pode citar, a porta das frases (aos pedaços), o
/// pedido de parar e as medidas.
typedef AskTurn = ({
  AssistantContext context,
  AssistantTools tools,
  Set<int> known,
  SpokenGate? gate,
  bool quick,
  AskCancellation cancellation,
  AskTrace trace,
});

/// O laço da conversa (ADR-021): o modelo responde em texto, ou pede
/// ferramentas; cada pedido é atendido e devolvido a ele, até
/// [maxToolRounds] vezes.
final class AssistantLoop {
  /// Cria o laço sobre o cliente de IA [client].
  const new({
    required this.client,
    required this.budget,
    required this.breaker,
    required this.timeout,
    required this.deadline,
  });

  /// O cliente da IA.
  final ChatClient client;

  /// O orçamento de tokens.
  final TokenBudget budget;

  /// O disjuntor da conversa.
  final CircuitBreaker breaker;

  /// Quanto esperar por cada chamada à IA.
  final Duration timeout;

  /// Quanto a pergunta inteira pode levar.
  final Duration deadline;

  /// Quantas rodadas de ferramenta uma pergunta pode disparar. Ver, corrigir
  /// e calcular cabem em três; as outras existem para o modelo corrigir um
  /// argumento recusado.
  static const maxToolRounds = 5;

  /// O teto de cada resposta: seis frases cabem, com folga.
  static const _maxTokens = 900;

  /// Conversa até haver resposta. [messages] cresce com cada pedido de
  /// ferramenta e cada resultado, e é o que vai inteiro na chamada seguinte;
  /// [actions] recebe o que foi gravado, na hora, para não se perder se a
  /// conversa parar no meio.
  ///
  /// A resposta com valor sem origem (RN-943) volta ao modelo **uma vez**, com
  /// os valores apontados; se insistir, sai a resposta de formato fixo
  /// (RN-945), que é melhor que um número errado dito com segurança. Na
  /// resposta refeita, a porta das frases fecha: o que vier não sai mais
  /// aos pedaços.
  Future<AssistantAnswer> run(
    List<ChatMessage> messages,
    AskTurn turn,
    List<AssistantAction> actions,
  ) async {
    final elapsed = Stopwatch()..start();
    var corrected = false;
    // A resposta refeita ganha uma volta a mais que as das ferramentas.
    for (var round = 0; round <= maxToolRounds + (corrected ? 1 : 0); round++) {
      // Na última rodada, sem ferramentas: o modelo responde com o que tem.
      final offered = round < maxToolRounds ? turn.tools.offered : <ChatTool>[];
      final reply = await _call(messages, offered, turn, elapsed);
      turn.gate?.endRound(answered: !reply.wantsTools);
      if (reply.wantsTools) {
        await _runTools(reply, messages, turn, actions);
        continue;
      }
      final unknown = _unknown(reply.content, turn.known);
      if (unknown.isEmpty && !AssistantAnswer.isMarkup(reply.content)) {
        return AssistantAnswer.fromText(reply.content, actions: actions) ??
            AssistantAnswer.fallback(actions: actions);
      }
      turn.gate?.close();
      if (corrected) break;
      corrected = true;
      messages.addAll(_askAgain(reply.content, unknown));
    }
    return AssistantAnswer.fallback(actions: actions);
  }

  /// O pedido de refazer a resposta [content]: por valor sem origem, ou por
  /// ter vindo como código de ferramenta, que não volta para a conversa.
  static List<ChatMessage> _askAgain(String content, List<int> unknown) =>
      AssistantAnswer.isMarkup(content)
      ? [
          const ChatMessage.assistant('…'),
          const ChatMessage.user(AssistantPrompt.plainTextRequest),
        ]
      : [
          ChatMessage.assistant(content),
          ChatMessage.user(AssistantPrompt.amountCorrection(unknown)),
        ];

  /// Os valores sem origem de [content], conferido como a tela vai mostrar:
  /// sem a marcação, que escondia "R$ **123,45**" da conferência.
  static List<int> _unknown(String content, Set<int> known) =>
      AmountCheck.unknownIn(AssistantAnswer.plain(content), known);

  /// Atende os pedidos de ferramenta de [reply], devolve os resultados ao
  /// modelo em [messages] e anota em [turn] os valores que eles trouxeram.
  /// Cada ferramenta é uma chance de parar antes de gravar.
  Future<void> _runTools(
    ChatReply reply,
    List<ChatMessage> messages,
    AskTurn turn,
    List<AssistantAction> actions,
  ) async {
    messages.add(
      ChatMessage.assistant(reply.content, toolCalls: reply.toolCalls),
    );
    for (final call in reply.toolCalls) {
      turn.cancellation.check();
      final outcome = await turn.tools.run(call, known: turn.known);
      if (outcome.action case final action?) actions.add(action);
      turn.known
        ..addAll(AmountCheck.intsIn(call.arguments))
        ..addAll(AmountCheck.intsIn(outcome.result));
      messages.add(ChatMessage.tool(outcome.json, toolCallId: call.id));
    }
  }

  /// Uma chamada à IA, com o que sobra do prazo da pergunta inteira. Quem
  /// manda parar não espera a chamada que está no ar.
  Future<ChatReply> _call(
    List<ChatMessage> messages,
    List<ChatTool> tools,
    AskTurn turn,
    Stopwatch elapsed,
  ) async {
    turn.cancellation.check();
    final left = deadline - elapsed.elapsed;
    if (left <= Duration.zero) throw TimeoutException('prazo da pergunta');
    final askedAt = turn.trace.elapsed;
    final reply = await turn.cancellation.race(
      _paid(
        _ask(messages, tools, turn),
        turn,
      ).timeout(left < timeout ? left : timeout),
    );
    turn.trace.replied(reply, askedAt: askedAt);
    return reply;
  }

  /// A resposta de [call], com o custo no orçamento: os tokens são cobrados
  /// mesmo quando ninguém espera mais por ela.
  Future<ChatReply> _paid(Future<ChatReply> call, AskTurn turn) async {
    final reply = await call;
    breaker.recordSuccess();
    await budget.record(turn.context.month, reply);
    return reply;
  }

  /// O pedido à IA; com a porta das frases, aos pedaços.
  Future<ChatReply> _ask(
    List<ChatMessage> messages,
    List<ChatTool> tools,
    AskTurn turn,
  ) {
    final gate = turn.gate;
    if (gate == null) {
      return client.converse(
        messages: messages,
        tools: tools,
        maxTokens: _maxTokens,
      );
    }
    return client.converseStreaming(
      messages: messages,
      tools: tools,
      maxTokens: _maxTokens,
      onText: gate.add,
      quick: turn.quick,
    );
  }
}
