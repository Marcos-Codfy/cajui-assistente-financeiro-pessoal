import 'package:domain/domain.dart';
import 'package:persistence/persistence.dart';
import 'package:server/src/ai/ai_statement_reader.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/app.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/auth/household_key.dart';
import 'package:server/src/auth/session_book.dart';
import 'package:server/src/demo/demo_chat_client.dart';
import 'package:server/src/system_clock.dart';
import 'package:shelf/shelf.dart';

/// O servidor do Cajui no modo de demonstração: o mesmo `App` da VM, com a
/// Juju de demonstração no lugar do modelo de linguagem e uma chave de
/// acesso conhecida.
///
/// Existe para quem avalia o projeto rodar tudo sem conta, chave de IA nem
/// servidor na nuvem. O app de demonstração o sobe dentro do próprio
/// celular e fala com ele por HTTP, sem rede: o caminho de cada pedido é o
/// mesmo da produção.
abstract final class DemoServer {
  /// A chave de acesso da demonstração. Pública de propósito: o servidor
  /// de demonstração só existe dentro do aparelho e só guarda dado inventado.
  static const accessKey = 'demonstracao-do-cajui';

  /// O tratador HTTP sobre o registro [store], já aberto.
  static Handler handler(
    EventStore store, {
    Clock clock = const SystemClock(),
  }) {
    final budget = TokenBudget(store, monthlyLimit: 2000000);
    final client = DemoChatClient();
    final breaker = CircuitBreaker();
    final app = App(
      store: store,
      clock: clock,
      log: (_) {},
      sessions: SessionBook(),
      assistant: AssistantService(
        client: client,
        budget: budget,
        breaker: breaker,
      ),
      statementReader: AiStatementReader(
        client: client,
        budget: budget,
        breaker: breaker,
      ),
      householdKey: HouseholdKey(accessKey),
    );
    return app.handler;
  }
}
