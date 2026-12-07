import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

/// BL-139 · na conversa por voz, a Juju responde curto: o pedido leva o
/// aviso no cadastro; a conversa escrita, não.
void main() {
  Future<String> catalogSent(Map<String, Object?> body) async {
    final client = ToolChatClient([jujuText('Sobram mil reais.')]);
    final server = await TestApp.start(
      assistant: (store) => AssistantService(
        client: client,
        budget: TokenBudget(store, monthlyLimit: 1000000),
        breaker: CircuitBreaker(),
      ),
    );
    final (status, _) = await server.call(
      'POST',
      '/v1/assistant/ask',
      body: body,
      token: server.token(),
    );
    expect(status, 200);
    return client.conversations.first[1].content;
  }

  test('a pergunta da conversa por voz pede resposta curta e falada', () async {
    final catalog = await catalogSent({
      'message': 'quanto sobra?',
      'voice': true,
    });

    expect(catalog, contains('conversando por voz'));
    expect(catalog, contains('uma ou duas frases curtas'));
  });

  test('a conversa escrita não leva o aviso de voz', () async {
    final typed = await catalogSent({'message': 'quanto sobra?'});
    final notVoice = await catalogSent({
      'message': 'quanto sobra?',
      'voice': false,
    });

    expect(typed, isNot(contains('conversando por voz')));
    expect(notVoice, isNot(contains('conversando por voz')));
  });

  test('"voice" que não é booleano é recusado como pedido inválido', () async {
    final server = await TestApp.start();
    final (status, _) = await server.call(
      'POST',
      '/v1/assistant/ask',
      body: {'message': 'oi', 'voice': 'sim'},
      token: server.token(),
    );

    expect(status, 400);
  });
}
