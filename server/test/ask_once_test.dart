import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_registry.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';

import 'support/ask_house.dart';
import 'support/gated_chat_client.dart';
import 'support/juju_house.dart';
import 'support/tool_chat_client.dart';

/// Uma pergunta repetida não roda duas vezes, e uma pergunta interrompida
/// para antes de voltar à IA, sem perder o que já gravou.
void main() {
  group('repetir com o mesmo requestId', () {
    test('devolve o mesmo resultado, sem lançar de novo', () async {
      final client = ToolChatClient([
        jujuCall('lancar_despesa', askBakery),
        jujuText(r'Lancei R$ 50,00 em Padaria.'),
      ]);
      final server = await askHouse(client);
      final question = {'message': 'gastei 50 na padaria', 'requestId': 'p1'};

      final (_, first) = await askPost(server, 'ask', question);
      final (_, again) = await askPost(server, 'ask', question);

      expect(again, first);
      expect(again['actions']! as List, hasLength(1));
      expect(await askEntries(server), 1);
      expect(client.conversations, hasLength(2));
    });

    test('com a primeira ainda no ar, a segunda espera por ela', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', askBakery),
        jujuText('Lancei.'),
      ]);
      final server = await askHouse(client);
      final question = {'message': 'gastei 50 na padaria', 'requestId': 'p1'};

      final first = askPost(server, 'ask', question);
      await client.reached(1);
      final second = askPost(server, 'ask', question);
      client.release(0);
      await client.reached(2);
      client.release(1);

      expect((await second).$2, (await first).$2);
      expect(client.calls, 2);
      expect(await askEntries(server), 1);
    });

    test('outro aparelho com o mesmo identificador é outra pergunta', () async {
      final client = ToolChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await askHouse(client);
      final question = {'message': 'oi', 'requestId': 'p1'};

      final (_, mine) = await askPost(server, 'ask', question);
      final (_, other) = await askPost(
        server,
        'ask',
        question,
        device: 'outro',
      );

      expect([mine['text'], other['text']], ['Um.', 'Dois.']);
    });

    test('falha não fica guardada: repetir pergunta de verdade', () async {
      final client = ToolChatClient([], failWith: true);
      final server = await askHouse(client);
      final question = {'message': 'oi', 'requestId': 'p1'};

      expect((await askPost(server, 'ask', question)).$1, 503);
      expect((await askPost(server, 'ask', question)).$1, 503);

      expect(client.conversations, hasLength(2));
    });

    test('sem requestId, o app de antes continua como era', () async {
      final client = ToolChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await askHouse(client);

      final (_, first) = await askPost(server, 'ask', {'message': 'oi'});
      final (_, again) = await askPost(server, 'ask', {'message': 'oi'});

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
      final client = GatedChatClient([jujuCall('lancar_despesa', askBakery)]);
      final server = await askHouse(client);
      final asked = askPost(server, 'ask', {
        'message': 'gastei 50 na padaria',
        'requestId': 'p1',
      });
      await client.reached(1);

      final (status, body) = await askPost(server, 'stop', {'requestId': 'p1'});
      await asked;
      // A chamada que ficou no ar termina sozinha: gasta orçamento, e só.
      client.release(0);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(status, 200);
      expect(body['actions'], isEmpty);
      expect(client.calls, 1);
      expect(await askEntries(server), 0);
    });

    test('depois de gravar: o lançamento fica, e volta para o '
        'Desfazer', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', askBakery),
        jujuText('Lancei.'),
      ]);
      final server = await askHouse(client);
      final asked = askPost(server, 'ask', {
        'message': 'gastei 50 na padaria',
        'requestId': 'p1',
      });
      await client.reached(1);
      client.release(0);
      await client.reached(2);

      final (_, body) = await askPost(server, 'stop', {'requestId': 'p1'});
      await asked;

      final action = (body['actions']! as List).single as Map;
      expect(action['kind'], 'recorded');
      expect(await askEntries(server), 1);
    });

    test('antes de a pergunta chegar, vale para ela também', () async {
      final client = ToolChatClient([jujuText('Oi.')]);
      final server = await askHouse(client);

      await askPost(server, 'stop', {'requestId': 'p1'});
      await askPost(server, 'ask', {'message': 'oi', 'requestId': 'p1'});

      expect(client.conversations, isEmpty);
    });

    test('a repetição que esperava não refaz o que foi parado', () async {
      final client = GatedChatClient([jujuText('Um.'), jujuText('Dois.')]);
      final server = await askHouse(client);
      final question = {'message': 'oi', 'requestId': 'p1'};
      final first = askPost(server, 'ask', question);
      await client.reached(1);
      final second = askPost(server, 'ask', question);
      await pumpEventQueue();

      await askPost(server, 'stop', {'requestId': 'p1'});
      await first;
      await second;

      expect(client.calls, 1);
    });

    test('o aparelho que desliga no meio da resposta para o laço, por um '
        'servidor HTTP de verdade; a repetição recebe o que foi '
        'gravado', () async {
      final client = GatedChatClient([
        jujuCall('lancar_despesa', askBakery),
        jujuText('Lancei.'),
      ]);
      final house = await askHouse(client);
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
      final request = await http.post('127.0.0.1', server.port, askPath);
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

      final (_, again) = await askPost(
        house,
        'ask',
        question..remove('stream'),
      );
      expect(again['actions']! as List, hasLength(1));
      expect(client.calls, 2, reason: 'a IA não foi chamada de novo');
      expect(await askEntries(house), 1);
    });
  });
}

Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 800 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(done(), isTrue, reason: 'não aconteceu em 8 s');
}
