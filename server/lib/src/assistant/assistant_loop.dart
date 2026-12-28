import 'dart:async';
import 'dart:convert';

import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/answer_flaw.dart';
import 'package:server/src/assistant/ask_turn.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/proposal/proposal_answer.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/write_receipt.dart';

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
  ///
  /// Do mesmo jeito volta a resposta que diz ter gravado sem que nada tenha
  /// sido gravado (RN-1156). Insistindo, a pessoa lê que não foi gravado.
  ///
  /// No Inteligente, com nada gravado, o erro do rápido passa a pergunta ao mais capaz, que
  /// responde do zero e ainda tem direito à própria correção.
  Future<AssistantAnswer> run(
    List<ChatMessage> messages,
    AskTurn turn,
    List<AssistantAction> actions,
  ) async {
    final elapsed = Stopwatch()..start();
    AnswerFlaw? flaw;
    // Cada resposta refeita ganha uma volta a mais que as das ferramentas.
    var extra = 0;
    for (var round = 0; round <= maxToolRounds + extra; round++) {
      // Na última rodada, sem ferramentas: o modelo responde com o que tem.
      final canAsk = round < maxToolRounds;
      final reply = await _reply(messages, turn, elapsed, canAsk: canAsk);
      if (reply.wantsTools) {
        final says = await _runTools(reply, messages, turn, actions);
        if (says == null) continue;
        return _written(turn, actions, says);
      }
      turn.gate?.endRound(answered: true);
      final again = flaw != null;
      final wrote = actions.isNotEmpty;
      flaw = AnswerFlaw.of(reply.content, turn.known, wrote: wrote);
      if (flaw == null) return _answer(_whole(reply.content, turn), actions);
      turn.gate?.close();
      if (again) break;
      extra++;
      flaw = _redo(flaw, reply, messages, turn, wrote: wrote);
    }
    return _gaveUp(turn, actions, claimed: flaw?.claimed ?? false);
  }

  /// Prepara a segunda tentativa: o mais capaz responde do zero, e o mesmo
  /// modelo recebe o defeito [flaw] apontado. Devolve o que já foi corrigido.
  ///
  /// Com algo já gravado, só falta acertar a frase: não vale a espera da
  /// troca.
  static AnswerFlaw? _redo(
    AnswerFlaw flaw,
    ChatReply reply,
    List<ChatMessage> messages,
    AskTurn turn, {
    required bool wrote,
  }) {
    if (!wrote && turn.engine.rise()) return null;
    messages.addAll(flaw.askAgain(reply.content));
    return flaw;
  }

  /// As voltas acabaram sem uma resposta que possa sair.
  static AssistantAnswer _gaveUp(
    AskTurn turn,
    List<AssistantAction> actions, {
    required bool claimed,
  }) =>
      AssistantAnswer.told(turn.gate, actions) ??
      (claimed
          ? AssistantAnswer.notSaved
          : AssistantAnswer.fallback(actions: actions));

  /// Com uma proposta, ou com a resposta que a ferramenta já trouxe em
  /// [says], a conversa para aqui: a próxima fala é da pessoa.
  static AssistantAnswer _written(
    AskTurn turn,
    List<AssistantAction> actions,
    List<String> says,
  ) => ProposalAnswer.of(
    turn.drafts.proposals.isEmpty
        ? null
        : ProposalBatch([...turn.drafts.proposals]),
    actions,
    gate: turn.gate,
    isVoice: turn.engine.isVoice,
    isRich: turn.tools.draws,
    says: says,
  );

  static String _whole(String content, AskTurn turn) =>
      turn.gate?.whole(content) ?? content;

  static AssistantAnswer _answer(
    String content,
    List<AssistantAction> actions,
  ) =>
      AssistantAnswer.fromText(content, actions: actions) ??
      AssistantAnswer.fallback(actions: actions);

  /// Atende os pedidos de ferramenta de [reply], devolve os resultados ao
  /// modelo em [messages] e anota em [turn] os valores que eles trouxeram.
  /// Cada ferramenta é uma chance de parar antes de gravar.
  ///
  /// Devolve o que dizer quando as ferramentas já responderam tudo, e `null`
  /// quando a IA ainda tem o que escrever.
  Future<List<String>?> _runTools(
    ChatReply reply,
    List<ChatMessage> messages,
    AskTurn turn,
    List<AssistantAction> actions,
  ) async {
    turn.gate?.endRound(answered: false);
    final says = <String>[];
    final missed = <String>[];
    var isAnswered = true;
    messages.add(
      ChatMessage.assistant(reply.content, toolCalls: reply.toolCalls),
    );
    for (final call in reply.toolCalls) {
      turn.cancellation.check();
      final outcome = await turn.tools.run(call, known: turn.known);
      turn.engine.ran(call, refused: outcome.isRefused);
      if (outcome.says case final text?) says.add(text);
      if (outcome.missed(call) case final note?) missed.add(note);
      isAnswered &= outcome.says != null || outcome.action != null;
      turn.note(call, outcome, actions);
      messages.add(ChatMessage.tool(_told(outcome, turn), toolCallId: call.id));
    }
    // Com propostas prontas, a que foi recusada não some calada.
    if (turn.drafts.proposals.isNotEmpty) return [...says, ...missed];
    return isAnswered && says.isNotEmpty ? says : null;
  }

  /// O resultado que volta ao modelo. Na voz, o que foi gravado já é
  /// confirmado aqui, e o modelo fica sabendo o que a pessoa ouviu.
  static String _told(ToolOutcome outcome, AskTurn turn) {
    final (action, gate) = (outcome.action, turn.gate);
    if (action == null || gate == null || !turn.engine.isVoice) {
      return outcome.json;
    }
    final receipt = WriteReceipt.of(action);
    gate.tell(receipt);
    return jsonEncode({...outcome.result, 'ja_falado': receipt});
  }

  /// A resposta de quem deve responder agora. No Inteligente, o rápido pode
  /// passar a vez; e, com o mais capaz lotado, o rápido responde: melhor uma
  /// análise mais simples que nenhuma.
  Future<ChatReply> _reply(
    List<ChatMessage> messages,
    AskTurn turn,
    Stopwatch elapsed, {
    required bool canAsk,
  }) async {
    try {
      final reply = await _call(messages, turn, elapsed, canAsk: canAsk);
      if (!turn.engine.risesWith(reply)) return reply;
    } on ChatUnavailable catch (failure) {
      if (failure.rejected || !turn.engine.fallsBack()) rethrow;
    }
    // O que a troca descartou não é começo da resposta.
    turn.gate?.endRound(answered: false);
    return await _reply(messages, turn, elapsed, canAsk: canAsk);
  }

  /// Uma chamada à IA, com o que sobra do prazo da pergunta inteira. Quem
  /// manda parar não espera a chamada que está no ar.
  Future<ChatReply> _call(
    List<ChatMessage> messages,
    AskTurn turn,
    Stopwatch elapsed, {
    required bool canAsk,
  }) async {
    final tools = canAsk
        ? turn.engine.offering(turn.tools.offered)
        : const <ChatTool>[];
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
    turn.engine.replied(reply);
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

  /// O pedido à IA; com a porta das frases, aos pedaços. O modelo rápido só
  /// se pede por esse caminho, mesmo sem ninguém ouvindo as frases.
  Future<ChatReply> _ask(
    List<ChatMessage> messages,
    List<ChatTool> tools,
    AskTurn turn,
  ) {
    final gate = turn.gate;
    if (gate == null && !turn.engine.isQuick) {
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
      onText: gate?.add ?? (_) {},
      quick: turn.engine.isQuick,
    );
  }
}
