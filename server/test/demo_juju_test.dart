import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/demo/demo_chat_client.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/sample_bodies.dart';
import 'support/test_app.dart';

/// O servidor de sempre com a Juju de demonstração no lugar do modelo: as
/// ferramentas, as regras e a conferência de valores são as de produção.
Future<(TestApp, String)> _demoServer() async {
  final server = await TestApp.start(
    assistant: (store) => AssistantService(
      client: DemoChatClient(),
      budget: TokenBudget(store, monthlyLimit: 1000000),
      breaker: CircuitBreaker(),
    ),
  );
  final token = server.token();
  for (final category in [groceriesBody, _bakery]) {
    await server.call('POST', '/v1/categories', body: category, token: token);
  }
  await server.call('POST', '/v1/entries', body: entryBody(), token: token);
  return (server, token);
}

const _bakery = <String, Object?>{
  'id': 'bakery',
  'name': 'Padaria',
  'block': 'variable',
  'groupId': 'food',
  'voucherEligible': true,
};

Future<String> _ask(TestApp server, String token, String message) async {
  final (_, body) = await server.call(
    'POST',
    '/v1/assistant/ask',
    body: {'message': message},
    token: token,
  );
  return '${body['text']}';
}

int _count(TestApp server, String type) =>
    server.store.events.where((event) => event.type == type).length;

void main() {
  group('Juju de demonstração', () {
    test('"gastei 12 na padaria" lança 12 reais em Padaria, pelo registro '
        'de verdade', () async {
      final (server, token) = await _demoServer();
      final before = _count(server, 'entry.created');

      final said = await _ask(server, token, 'gastei 12 na padaria');

      expect(_count(server, 'entry.created'), before + 1);
      expect(said, contains('12,00'));
      expect(said, contains('Padaria'));
    });

    test('"era 15" corrige o mesmo lançamento, sem criar outro', () async {
      final (server, token) = await _demoServer();
      await _ask(server, token, 'gastei 12 na padaria');
      final created = _count(server, 'entry.created');

      final said = await _ask(server, token, 'era 15');

      expect(_count(server, 'entry.created'), created);
      expect(_count(server, 'entry.revised'), 1);
      expect(said, contains('15,00'));
    });

    test(
      '"cancela o mercado" cancela o mercado, não o último lançado',
      () async {
        final (server, token) = await _demoServer();
        await _ask(server, token, 'gastei trinta conto na padaria');

        final said = await _ask(server, token, 'cancela o mercado');

        expect(said, startsWith('Cancelei Mercado Boa Compra'));
        final listed = await _ask(server, token, 'meus lançamentos');
        expect(listed, contains('30,00'));
      },
    );

    test('"cancela" sem gasto lançado na conversa acha o mais recente pela '
        'listagem', () async {
      final (server, token) = await _demoServer();

      final said = await _ask(server, token, 'cancela o último');

      expect(said, startsWith('Cancelei'));
    });

    test('"o que gastei?" lista o mês com os totais que a ferramenta '
        'devolveu', () async {
      final (server, token) = await _demoServer();

      final said = await _ask(server, token, 'o que gastei este mês?');

      expect(said, contains('Mercado'));
      expect(said, contains('No mês:'));
    });

    test('pergunta sobre a sobra responde com os números do resumo', () async {
      final (server, token) = await _demoServer();
      await server.call(
        'POST',
        '/v1/facts',
        body: houseBudgetFact(),
        token: token,
      );

      final said = await _ask(server, token, 'quanto sobra este mês?');

      expect(said, anyOf(contains('Sobra do mês'), contains('Faltam')));
      expect(said, isNot(contains('Não consegui responder')));
    });

    test('pergunta de conceito responde com o trecho da ajuda, que passa '
        'pela conferência de valores', () async {
      final (server, token) = await _demoServer();

      final said = await _ask(server, token, 'cartão de crédito é despesa?');

      expect(said, startsWith('Cartão de crédito:'));
      expect(said, contains('forma de pagamento'));
    });

    test('frase fora do roteiro recebe exemplos, e nada é gravado', () async {
      final (server, token) = await _demoServer();
      int entries() =>
          server.store.events.where((e) => e.type.startsWith('entry')).length;
      final before = entries();

      final said = await _ask(server, token, 'qual a capital da França?');

      expect(said, contains('Experimente'));
      expect(entries(), before);
    });
  });
}
