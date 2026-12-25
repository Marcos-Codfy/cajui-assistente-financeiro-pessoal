import 'dart:convert';
import 'dart:io';

import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/deepseek_chat_client.dart';
import 'package:test/test.dart';

/// Um provedor de mentira que responde com [statuses], na ordem.
Future<({DeepSeekChatClient client, List<int> seen})> _provider(
  List<int> statuses, {
  String? retryAfter,
}) async {
  final provider = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => provider.close(force: true));
  final seen = <int>[];
  provider.listen((request) async {
    await request.drain<void>();
    final status = statuses[seen.length];
    seen.add(status);
    if (retryAfter != null) {
      request.response.headers.set('retry-after', retryAfter);
    }
    request.response
      ..statusCode = status
      ..write(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'oi'},
              'finish_reason': 'stop',
            },
          ],
          'usage': {'prompt_tokens': 1, 'completion_tokens': 1},
        }),
      );
    await request.response.close();
  });
  final client = DeepSeekChatClient(
    apiKey: 'ficticia',
    endpoint: Uri.parse('http://127.0.0.1:${provider.port}/'),
  );
  return (client: client, seen: seen);
}

void main() {
  group('E-AI-01 · provedor cheio', () {
    test('uma recusa passageira não chega à pessoa', () async {
      final (:client, :seen) = await _provider([429, 200]);

      final reply = await client.complete(system: '', user: '', maxTokens: 1);

      expect(reply.content, 'oi');
      expect(seen, [429, 200]);
    });

    test('recusou duas vezes, ou pediu espera: não insiste', () async {
      final twice = await _provider([503, 503, 200]);
      final waits = await _provider([429, 200], retryAfter: '30');

      for (final (each, times) in [(twice, 2), (waits, 1)]) {
        await expectLater(
          each.client.complete(system: '', user: '', maxTokens: 1),
          throwsA(isA<ChatUnavailable>()),
        );
        expect(each.seen, hasLength(times));
      }
    });

    test('sem crédito ou chave errada não se tenta de novo', () async {
      final (:client, :seen) = await _provider([402, 200]);

      await expectLater(
        client.complete(system: '', user: '', maxTokens: 1),
        throwsA(isA<ChatUnavailable>()),
      );
      expect(seen, [402]);
    });
  });
}
