import 'package:domain/domain.dart';
import 'package:persistence/persistence.dart';
import 'package:server/src/ai/ai_receipt_classifier.dart';
import 'package:server/src/ai/ai_statement_reader.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/conversation_window.dart';

/// As peças que falam com a IA: o classificador de comprovantes, o
/// assistente e o leitor de extrato.
///
/// O orçamento de tokens é **um só** para as três (RN-960). O disjuntor é um
/// por uso: antes era o mesmo, e três fotos que falhavam deixavam a conversa
/// fora do ar por dois minutos.
final class AiPieces {
  /// Sem credencial da IA: classifica só pelas regras locais, e o resto diz
  /// que está fora do ar.
  const new none()
    : classifier = const RuleBasedClassifier(),
      assistant = null,
      statements = null;

  /// As três peças sobre o mesmo [client] e o mesmo orçamento, guardado em
  /// [store]. [warn] recebe os avisos, que nunca levam conteúdo, e [window] é
  /// a conversa que sobrevive ao reinício; sem ela, a conversa fica só na
  /// memória.
  factory over(
    ChatClient client,
    EventStore store, {
    int monthlyTokens = 2000000,
    void Function(String line)? warn,
    ConversationWindow? window,
  }) {
    final budget = TokenBudget(store, monthlyLimit: monthlyTokens);
    return AiPieces._(
      classifier: AiReceiptClassifier(
        client: client,
        budget: budget,
        breaker: CircuitBreaker(),
        warn: warn,
      ),
      assistant: AssistantService(
        client: client,
        budget: budget,
        breaker: CircuitBreaker(),
        window: window,
      ),
      statements: AiStatementReader(
        client: client,
        budget: budget,
        breaker: CircuitBreaker(),
        warn: warn,
      ),
    );
  }

  const new _({
    required this.classifier,
    required this.assistant,
    required this.statements,
  });

  /// Quem classifica comprovantes.
  final ReceiptClassifier classifier;

  /// Quem conversa; nulo sem a credencial.
  final AssistantService? assistant;

  /// Quem lê extrato; nulo sem a credencial.
  final AiStatementReader? statements;
}
