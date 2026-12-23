/// Uma casa com a Juju de mentira e uma categoria, para os testes de
/// pergunta repetida, parada e medida.
library;

import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_service.dart';

import 'sample_bodies.dart';
import 'test_app.dart';

const askPath = '/v1/assistant/ask';

const Map<String, Object?> askBakery = {
  'descricao': 'Padaria',
  'valor_centavos': 5000,
  'categoria_id': 'groceries',
  'forma': 'débito',
};

Future<TestApp> askHouse(ChatClient client) async {
  final server = await TestApp.start(
    assistant: (store) => AssistantService(
      client: client,
      budget: TokenBudget(store, monthlyLimit: 1000000),
      breaker: CircuitBreaker(),
    ),
  );
  await server.call(
    'POST',
    '/v1/categories',
    body: groceriesBody,
    token: server.token(),
  );
  return server;
}

Future<(int, Map<String, Object?>)> askPost(
  TestApp server,
  String route,
  Map<String, Object?> body, {
  String device = 'celular',
}) => server.call(
  'POST',
  '/v1/assistant/$route',
  body: body,
  token: server.token(),
  headers: {'x-cajui-device': device},
);

Future<int> askEntries(TestApp server) async {
  final (_, body) = await server.call(
    'GET',
    '/v1/entries',
    token: server.token(),
  );
  return (body['entries']! as List).length;
}
