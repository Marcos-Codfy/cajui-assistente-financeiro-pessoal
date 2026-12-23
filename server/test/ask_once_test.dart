import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_registry.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';

import 'support/gated_chat_client.dart';
import 'support/juju_house.dart';
import 'support/sample_bodies.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

const Map<String, Object?> _bakery = {
  'descricao': 'Padaria',
  'valor_centavos': 5000,
  'categoria_id': 'groceries',
  'forma': 'débito',
};

Future<TestApp> _house(ChatClient client) async {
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

Future<(int, Map<String, Object?>)> _post(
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

Future<int> _entries(TestApp server) async {
  final (_, body) = await server.call(
    'GET',
    '/v1/entries',
    token: server.token(),
  );
  return (body['entries']! as List).length;
}

/// Uma pergunta repetida não roda duas vezes, e uma pergunta interrompida
/// para antes de voltar à IA, sem perder o que já gravou.
void main() {
  group('repetir com o mesmo requestId', () {
    test('devolve o mesmo resultado, sem lançar de novo', () async {
      final client = ToolChatClient([
        jujuCall('lancar_despesa', _bakery),
        jujuText(r'Lancei R$ 50,00 em Padaria.'),
      ]);
      final server = await _house(client);
      final question = {'message': 'gastei 50 na padaria', 'requestId': 'p1'};

      final (_, first) = await _post(server, 'ask', question);
      final (_, again) = await _post(server, 'ask', question);

      expect(again, first);
      expect(again['actions']! as List, hasLength(1));
      expect(await _entries(server), 1);
      expect(client.conversations, hasLength(2));
    });

    test('com a primeira ainda no ar, a segunda espera por ela', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', _bakery),
        jujuText('Lancei.'),
      ]);
      final server = await _house(client);
      final question = {'message': 'gastei 50 na padaria', 'requestId': 'p1'};

      final first = _post(server, 'ask', question);
      await client.reached(1);
      final second = _post(server, 'ask', question);
      client.release(0);
      await client.reached(2);
      client.release(1);

      expect((await second).$2, (await first).$2);
      expect(client.calls, 2);
      expect(await _entries(server), 1);
    });

    test('outro aparelho com o mesmo identificador é outra pergunta', () async {
      final client = ToolChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await _house(client);
      final question = {'message': 'oi', 'requestId': 'p1'};

      final (_, mine) = await _post(server, 'ask', question);
      final (_, other) = await _post(server, 'ask', question, device: 'outro');

      expect([mine['text'], other['text']], ['Um.', 'Dois.']);
    });

    test('falha não fica guardada: repetir pergunta de verdade', () async {
      final client = ToolChatClient([], failWith: true);
      final server = await _house(client);
      final question = {'message': 'oi', 'requestId': 'p1'};

      expect((await _post(server, 'ask', question)).$1, 503);
      expect((await _post(server, 'ask', question)).$1, 503);

      expect(client.conversations, hasLength(2));
    });

    test('sem requestId, o app de antes continua como era', () async {
      final client = ToolChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await _house(client);

      final (_, first) = await _post(server, 'ask', {'message': 'oi'});
      final (_, again) = await _post(server, 'ask', {'message': 'oi'});

      expect([first['text'], again['text']], ['Um.', 'Dois.']);
    });

    test('o resultado vence em minutos', () async {
      var now = DateTime(2026, 9, 20, 12);
      final asks = AskRegistry(now: () => now);
      var runs = 0;
      Future<AssistantOutcome> ask() async {
        runs++;
        return (
          answer: const AssistantAnswer(text: 'Oi.'),
          error: null,
          retryAfterSeconds: null,
        );
      }

      await asks.run('k', AskCancellation(), ask);
      await asks.run('k', AskCancellation(), ask);
      expect(runs, 1);

      now = now.add(asks.keepFor);
      await asks.run('k', AskCancellation(), ask);
      expect(runs, 2);
    });
  });

  group('parar', () {
    test('no meio da ida à IA: volta na hora, sem ferramenta nem outra '
        'chamada', () async {
      final client = GatedChatClient([jujuCall('lancar_despesa', _bakery)]);
      final server = await _house(client);
      final asked = _post(server, 'ask', {
        'message': 'gastei 50 na padaria',
        'requestId': 'p1',
      });
      await client.reached(1);

      final (status, body) = await _post(server, 'stop', {'requestId': 'p1'});
      await asked;
      // A chamada que ficou no ar termina sozinha: gasta orçamento, e só.
      client.release(0);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(status, 200);
      expect(body['actions'], isEmpty);
      expect(client.calls, 1);
      expect(await _entries(server), 0);
    });

    test('depois de gravar: o lançamento fica, e volta para o '
        'Desfazer', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', _bakery),
        jujuText('Lancei.'),
      ]);
      final server = await _house(client);
      final asked = _post(server, 'ask', {
        'message': 'gastei 50 na padaria',
        'requestId': 'p1',
      });
      await client.reached(1);
      client.release(0);
      await client.reached(2);

      final (_, body) = await _post(server, 'stop', {'requestId': 'p1'});
      await asked;

      final action = (body['actions']! as List).single as Map;
      expect(action['kind'], 'recorded');
      expect(await _entries(server), 1);
    });

    test('antes de a pergunta chegar, vale para ela também', () async {
      final client = ToolChatClient([jujuText('Oi.')]);
      final server = await _house(client);

      await _post(server, 'stop', {'requestId': 'p1'});
      await _post(server, 'ask', {'message': 'oi', 'requestId': 'p1'});

      expect(client.conversations, isEmpty);
    });

    test('a repetição que esperava não refaz o que foi parado', () async {
      final client = GatedChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await _house(client);
      final question = {'message': 'oi', 'requestId': 'p1'};
      final first = _post(server, 'ask', question);
      await client.reached(1);
      final second = _post(server, 'ask', question);
      await pumpEventQueue();

      await _post(server, 'stop', {'requestId': 'p1'});
      await first;
      await second;

      expect(client.calls, 1);
    });

    test('o aparelho que desliga no meio da resposta para o laço, por um '
        'servidor HTTP de verdade; a repetição recebe o que foi '
        'gravado', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', _bakery),
        jujuText('Lancei.'),
      ]);
      final house = await _house(client);
      final server = await io.serve(
        house.app.handler,
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => server.close(force: true));
      final question = {
        'message': 'gastei 50 na padaria',
        'requestId': 'p1',
        'stream': true,
      };
      final http = HttpClient();
      final request = await http.post('127.0.0.1', server.port, _askPath);
      request.headers
        ..set('authorization', 'Bearer ${house.token()}')
        ..set('x-cajui-device', 'celular');
      request.write(jsonEncode(question));
      final response = await request.close();
      final reading = response.listen((_) {}, onError: (Object _) {});
      await client.reached(1);
      client.release(0);
      await client.reached(2);

      await reading.cancel();
      http.close(force: true);
      await _until(() => house.logs.any((line) => line.contains('"ask"')));

      final (_, again) = await _post(house, 'ask', question..remove('stream'));
      expect(again['actions']! as List, hasLength(1));
      expect(client.calls, 2, reason: 'a IA não foi chamada de novo');
      expect(await _entries(house), 1);
    });
  });

  test('RNF-SEC-12 · cada pergunta deixa uma linha de medidas, sem nada do '
      'que foi dito', () async {
    final server = await _house(
      ToolChatClient([
        jujuCall('lancar_despesa', _bakery),
        jujuText('Lancei na Padaria.'),
      ]),
    );
    await server.callLines(
      _askPath,
      body: {'message': 'gastei 50 na padaria', 'voice': true, 'stream': true},
      token: server.token(),
    );

    final raw = server.logs.singleWhere((line) => line.contains('"ask"'));
    final line = jsonDecode(raw) as Map<String, Object?>;
    expect(line, containsPair('voice', true));
    expect(line, containsPair('toolRounds', 1));
    expect(line, containsPair('promptTokens', 1800));
    expect(line, containsPair('result', 'answered'));
    expect(line['firstSentenceMs'], isA<int>());
    expect(line['totalMs'], isA<int>());
    expect(line['ref'], isNotEmpty);
    expect(raw.toLowerCase(), isNot(contains('padaria')));
    expect(raw, isNot(contains('5000')));
  });
}

const _askPath = '/v1/assistant/ask';

Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 800 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(done(), isTrue, reason: 'não aconteceu em 8 s');
}
