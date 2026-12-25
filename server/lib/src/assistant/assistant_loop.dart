import 'dart:async';
import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_context.dart';
import 'package:server/src/assistant/assistant_prompt.dart';
import 'package:server/src/assistant/assistant_tools.dart';
import 'package:server/src/assistant/claim_check.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_answer.dart';
import 'package:server/src/assistant/proposal/proposal_batch.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/write_receipt.dart';

/// O que acompanha uma pergunta pelo laço inteiro: o mês, as ferramentas,
/// os valores que a resposta pode citar, a porta das frases (aos pedaços), o
/// pedido de parar, as medidas, o que foi gravado, para o histórico, e o que
/// espera o sim da pessoa e o que o app vai desenhar.
typedef AskTurn = ({
  AssistantContext context,
  AssistantTools tools,
  Set<int> known,
  SpokenGate? gate,
  bool quick,
  AskCancellation cancellation,
  AskTrace trace,
  List<ChatMessage> written,
  List<Proposal> proposals,
  List<AnswerPiece> pieces,
});

/// O defeito de uma resposta: diz que gravou sem gravar, ou cita valores sem
/// origem. Sem nenhum dos dois, o texto é código de ferramenta.
typedef _Flaw = ({bool claimed, List<int> unknown});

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
  Future<AssistantAnswer> run(
    List<ChatMessage> messages,
    AskTurn turn,
    List<AssistantAction> actions,
  ) async {
    final elapsed = Stopwatch()..start();
    _Flaw? flaw;
    // A resposta refeita ganha uma volta a mais que as das ferramentas.
    int last() => maxToolRounds + (flaw == null ? 0 : 1);
    for (var round = 0; round <= last(); round++) {
      // Na última rodada, sem ferramentas: o modelo responde com o que tem.
      final offered = round < maxToolRounds ? turn.tools.offered : <ChatTool>[];
      final reply = await _call(messages, offered, turn, elapsed);
      if (reply.wantsTools) {
        final says = await _runTools(reply, messages, turn, actions);
        if (says != null) return _written(turn, actions, says);
        continue;
      }
      turn.gate?.endRound(answered: true);
      final again = flaw != null;
      flaw = _flawOf(reply.content, turn, wrote: actions.isNotEmpty);
      if (flaw == null) return _answer(_whole(reply.content, turn), actions);
      turn.gate?.close();
      if (again) break;
      messages.addAll(_askAgain(reply.content, flaw));
    }
    if (AssistantAnswer.told(turn.gate, actions) case final told?) return told;
    return flaw != null && flaw.claimed
        ? AssistantAnswer.notSaved
        : AssistantAnswer.fallback(actions: actions);
  }

  /// Com uma proposta, ou com a resposta que a ferramenta já trouxe em
  /// [says], a conversa para aqui: a próxima fala é da pessoa.
  static AssistantAnswer _written(
    AskTurn turn,
    List<AssistantAction> actions,
    List<String> says,
  ) => ProposalAnswer.of(
    turn.proposals.isEmpty ? null : ProposalBatch([...turn.proposals]),
    actions,
    gate: turn.gate,
    isVoice: turn.quick,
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

  /// O que impede a resposta [content] de sair; `null` quando nada impede.
  static _Flaw? _flawOf(String content, AskTurn turn, {required bool wrote}) {
    final flaw = (
      claimed: !wrote && ClaimCheck.isIn(content),
      unknown: _unknown(content, turn.known),
    );
    final clean = !flaw.claimed && flaw.unknown.isEmpty;
    return clean && !AssistantAnswer.isMarkup(content) ? null : flaw;
  }

  /// O que se acrescenta para refazer a resposta [content]: a gravação que não
  /// houve ou os valores sem origem. O código de ferramenta no lugar do texto
  /// é um tropeço do modelo, e aí se repete a mesma pergunta, sem pôr o tropeço na conversa.
  static List<ChatMessage> _askAgain(String content, _Flaw flaw) => [
    if (flaw.claimed || flaw.unknown.isNotEmpty) ...[
      ChatMessage.assistant(content),
      ChatMessage.user(
        flaw.claimed
            ? AssistantPrompt.claimCorrection
            : AssistantPrompt.amountCorrection(flaw.unknown),
      ),
    ],
  ];

  /// Os valores sem origem de [content], conferido como a tela vai mostrar:
  /// sem a marcação, que escondia "R$ **123,45**" da conferência.
  static List<int> _unknown(String content, Set<int> known) =>
      AmountCheck.unknownIn(AssistantAnswer.plain(content), known);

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
      if (outcome.piece case final piece?) turn.pieces.add(piece);
      if (outcome.says case final text?) says.add(text);
      if (outcome.missed(call) case final name?) missed.add(name);
      isAnswered &= outcome.says != null || outcome.action != null;
      if (outcome.proposal case final proposal?) turn.proposals.add(proposal);
      if (outcome.action case final action?) {
        actions.add(action);
        turn.gate?.recordWrite();
        turn.written.addAll(_exchange(call, outcome));
      }
      turn.known
        ..addAll(AmountCheck.intsIn(call.arguments))
        ..addAll(AmountCheck.intsIn(outcome.result));
      messages.add(ChatMessage.tool(_told(outcome, turn), toolCallId: call.id));
    }
    // Com propostas prontas, a que foi recusada não some calada.
    if (turn.proposals.isNotEmpty) return [...says, ?_left(missed)];
    return isAnswered && says.isNotEmpty ? says : null;
  }

  static String? _left(List<String> names) => names.isEmpty
      ? null
      : 'Não preparei ${names.join(', ')}: veja se já está no cadastro.';

  /// O resultado que volta ao modelo. Na voz, o que foi gravado já é
  /// confirmado aqui, e o modelo fica sabendo o que a pessoa ouviu.
  static String _told(ToolOutcome outcome, AskTurn turn) {
    final (action, gate) = (outcome.action, turn.gate);
    if (action == null || gate == null || !turn.quick) return outcome.json;
    final receipt = WriteReceipt.of(action);
    gate.tell(receipt);
    return jsonEncode({...outcome.result, 'ja_falado': receipt});
  }

  /// O pedido [call] e o resultado dele, como ficam no histórico.
  static List<ChatMessage> _exchange(ToolCall call, ToolOutcome outcome) => [
    ChatMessage.assistant('', toolCalls: [call]),
    ChatMessage.tool(outcome.json, toolCallId: call.id),
  ];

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
