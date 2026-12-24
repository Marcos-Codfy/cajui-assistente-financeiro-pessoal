import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_cancelled.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_context.dart';
import 'package:server/src/assistant/assistant_loop.dart';
import 'package:server/src/assistant/assistant_prompt.dart';
import 'package:server/src/assistant/assistant_tools.dart';
import 'package:server/src/assistant/coach_context.dart';
import 'package:server/src/assistant/conversation_window.dart';
import 'package:server/src/assistant/proposal/proposal.dart';
import 'package:server/src/assistant/proposal/proposal_desk.dart';
import 'package:server/src/assistant/spoken_gate.dart';

/// O que saiu de uma pergunta: a resposta, ou o erro do catálogo. Sem
/// nenhum dos dois, quem perguntou mandou parar antes de algo ser gravado.
typedef AssistantOutcome = ({
  AssistantAnswer? answer,
  ErrorCode? error,
  int? retryAfterSeconds,
});

/// Atende uma pergunta ao assistente (ADR-021).
///
/// Confere o orçamento e o disjuntor, monta a conversa e a entrega ao laço
/// ([AssistantLoop]). O que a IA fez no livro no caminho vai junto com a
/// resposta, inclusive quando ela cai ou é interrompida depois de gravar.
final class AssistantService {
  /// Cria o serviço sobre o cliente de IA [client].
  new({
    required this.client,
    required this.budget,
    required this.breaker,
    ConversationWindow? window,
    ProposalDesk? proposals,
    this.timeout = const Duration(seconds: 40),
    this.deadline = const Duration(seconds: 45),
  }) : window = window ?? ConversationWindow(),
       proposals = proposals ?? ProposalDesk();

  /// O cliente da IA.
  final ChatClient client;

  /// O orçamento de tokens, o mesmo da classificação (RN-960).
  final TokenBudget budget;

  /// O disjuntor da conversa.
  final CircuitBreaker breaker;

  /// A janela da conversa de cada sessão.
  final ConversationWindow window;

  /// As mudanças no cadastro que esperam o sim (RN-1170).
  final ProposalDesk proposals;

  /// Quanto esperar por cada chamada à IA.
  final Duration timeout;

  /// Quanto a pergunta inteira pode levar, somadas todas as chamadas. Fica
  /// abaixo do que o app espera (50 s): a resposta — mesmo a de "fiz, mas
  /// não consegui redigir" — chega antes de o aparelho desistir e dizer que
  /// não deu, o que levava a pessoa a pedir de novo e lançar em dobro.
  final Duration deadline;

  /// Responde [message] da sessão [sessionId], com o [context] do mês, o
  /// [catalog] de categorias e cartões, e as [tools] que mexem no livro.
  /// [householdNames] são mascarados na pergunta antes de ela sair (RN-732):
  /// "mandei 500 para o Marcos" vai sem o Marcos. Com [onPiece], cada frase
  /// já conferida da resposta sai enquanto a IA escreve (BL-138); a resposta
  /// inteira continua vindo no fim. [onReset] avisa que as frases já
  /// soltas eram de uma rodada que pediu ferramentas. [quick] pede o modelo
  /// rápido, o da resposta falada; [cancellation] interrompe, e [trace]
  /// recebe as medidas de tempo. O limite de tokens é conferido antes de
  /// qualquer chamada sair (RN-962).
  Future<AssistantOutcome> ask({
    required String sessionId,
    required String message,
    required AssistantContext context,
    required Map<String, Object?> catalog,
    required AssistantTools tools,
    List<String> householdNames = const [],
    void Function(String piece)? onPiece,
    void Function()? onReset,
    bool quick = false,
    AskCancellation? cancellation,
    AskTrace? trace,
  }) async {
    if (_blocked(context.month) case final error?) return _failed(error);
    final question = _masked(message, householdNames);
    final known = _known(sessionId, context, catalog, question);
    final measure = trace ?? AskTrace(voice: quick, stream: onPiece != null);
    final talk = _messages(sessionId, question, context, catalog);
    return await _answer(sessionId, question, talk, (
      context: context,
      tools: tools,
      known: known,
      gate: _gate(known, onPiece, onReset, measure),
      quick: quick,
      cancellation: cancellation ?? AskCancellation(),
      trace: measure,
      written: <ChatMessage>[],
      proposals: <Proposal>[],
    ));
  }

  /// Trata [message] como o sim ou o não da proposta aberta de [sessionId]
  /// (RN-1171); `null` quando não é nenhum dos dois, e a pergunta segue para
  /// [ask]. Não passa pela IA, e por isso vale mesmo com ela fora do ar. O
  /// botão do app diz a qual proposta respondeu em [proposalId].
  Future<AssistantOutcome?> settle({
    required String sessionId,
    required String message,
    String? proposalId,
    void Function(String piece)? onPiece,
  }) async {
    final done = await proposals.settle(
      sessionId,
      message,
      proposalId: proposalId,
    );
    if (done == null) return null;
    final (:answer, :written) = done;
    window.add(
      sessionId,
      _masked(message, const []),
      answer.text,
      written: written,
    );
    onPiece?.call(answer.text);
    return (answer: answer, error: null, retryAfterSeconds: null);
  }

  ErrorCode? _blocked(BudgetMonth month) {
    if (!budget.hasRoomIn(month)) return ErrorCode.ai03;
    return breaker.allowsCall ? null : ErrorCode.ai01;
  }

  List<ChatMessage> _messages(
    String sessionId,
    String question,
    AssistantContext context,
    Map<String, Object?> catalog,
  ) => AssistantPrompt.messages(
    context: context,
    catalog: catalog,
    window: window.of(sessionId),
    message: question,
  );

  /// A conversa, e o que fazer quando a IA não responde no meio dela.
  Future<AssistantOutcome> _answer(
    String sessionId,
    String question,
    List<ChatMessage> messages,
    AskTurn turn,
  ) async {
    final actions = <AssistantAction>[];
    try {
      final answer = await _loop.run(messages, turn, actions);
      if (answer.proposal case final proposal?) {
        proposals.open(sessionId, proposal);
      } else {
        proposals.answered(sessionId, answer.text);
      }
      window.add(sessionId, question, answer.text, written: turn.written);
      return (answer: answer, error: null, retryAfterSeconds: null);
    } on AskCancelled {
      // A chamada que ficou no ar não solta mais frase nenhuma.
      turn.gate?.close();
      return _done(sessionId, question, actions, turn) ?? _stopped;
    } on ChatUnavailable catch (unavailable) {
      return _recover(sessionId, question, actions, turn) ??
          _down(unavailable.retryAfterSeconds);
    } on TimeoutException {
      return _recover(sessionId, question, actions, turn) ?? _down(null);
    }
  }

  /// A IA caiu **depois** de mexer no livro. O que foi gravado não pode
  /// sumir da resposta: antes, a pessoa lia "fora do ar", pedia de novo, e
  /// o gasto entrava duas vezes. Agora a resposta diz o que foi feito, com
  /// as ações para o app mostrar e desfazer. Sem ação, segue o erro.
  AssistantOutcome? _recover(
    String sessionId,
    String question,
    List<AssistantAction> actions,
    AskTurn turn,
  ) {
    final done = _done(sessionId, question, actions, turn);
    if (done != null) breaker.recordFailure();
    return done;
  }

  /// Quem perguntou mandou parar, e nada tinha sido gravado.
  static const AssistantOutcome _stopped = (
    answer: null,
    error: null,
    retryAfterSeconds: null,
  );

  /// A resposta de formato fixo com o que já foi gravado em [actions];
  /// `null` quando nada foi.
  AssistantOutcome? _done(
    String sessionId,
    String question,
    List<AssistantAction> actions,
    AskTurn turn,
  ) {
    if (actions.isEmpty) return null;
    final answer =
        AssistantAnswer.told(turn.gate, actions) ??
        AssistantAnswer.fallback(actions: actions);
    window.add(sessionId, question, answer.text, written: turn.written);
    return (answer: answer, error: null, retryAfterSeconds: null);
  }

  /// Os valores que a resposta pode citar (RN-943): os do resumo, os do
  /// cadastro e os que a pessoa digitou. Os das ferramentas entram no laço.
  Set<int> _known(
    String sessionId,
    AssistantContext context,
    Map<String, Object?> catalog,
    String question,
  ) => {
    ...AmountCheck.intsIn(context.toJson()),
    ...AmountCheck.intsIn(catalog),
    ...AmountCheck.typedIn(question),
    ...CoachContext.amountsIn(catalog),
    ..._saidBefore(sessionId),
  };

  /// Os valores das falas anteriores: os que a pessoa digitou e os que foram
  /// gravados. "Você lançou a farmácia?" se responde com o valor dela. Os
  /// das respostas ficam de fora: um saldo de antes já pode ter mudado.
  Set<int> _saidBefore(String sessionId) => {
    for (final turn in window.of(sessionId)) ...[
      ...AmountCheck.typedIn(turn.question),
      for (final message in turn.written)
        for (final call in message.toolCalls)
          ...AmountCheck.intsIn(call.arguments),
    ],
  };

  /// A pergunta mascarada antes de ser guardada ou enviada (RN-952), sem os
  /// nomes da casa (RN-732).
  static String _masked(String message, List<String> householdNames) =>
      PiiRedactor.redactSpeech(
        ReceiptText.clean(message),
        householdNames: householdNames,
      );

  /// A IA não respondeu. O provedor pedindo uma pausa é outro erro, com a
  /// contagem (E-AI-02); o resto é "fora do ar" (E-AI-01).
  AssistantOutcome _down(int? retryAfterSeconds) {
    breaker.recordFailure();
    return _failed(
      retryAfterSeconds == null ? ErrorCode.ai01 : ErrorCode.ai02,
      retryAfterSeconds,
    );
  }

  static AssistantOutcome _failed(ErrorCode code, [int? retryAfterSeconds]) =>
      (answer: null, error: code, retryAfterSeconds: retryAfterSeconds);

  /// A porta das frases, quando a resposta vai aos pedaços.
  static SpokenGate? _gate(
    Set<int> known,
    void Function(String piece)? onPiece,
    void Function()? onReset,
    AskTrace trace,
  ) {
    if (onPiece == null) return null;
    void send(String piece) {
      trace.sentence();
      onPiece(piece);
    }

    return SpokenGate(known: known, onPiece: send, onReset: onReset);
  }

  late final _loop = AssistantLoop(
    client: client,
    budget: budget,
    breaker: breaker,
    timeout: timeout,
    deadline: deadline,
  );
}
