import 'dart:convert';
import 'dart:io';

import 'package:domain/domain.dart';
import 'package:server/src/ai/ai_models.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/deepseek_chat_client.dart';
import 'package:server/src/ai_pieces.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/test_app.dart';

/// ADR-010 · que modelo atende cada uso, conferido no pedido que sai de
/// verdade para um provedor de mentira, e o disjuntor separado por uso.
void main() {
  group('o modelo de cada pedido', () {
    late HttpServer provider;
    late DeepSeekChatClient client;
    late List<Map<String, Object?>> asked;

    setUp(() async {
      asked = [];
      provider = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) async {
          final body = jsonDecode(
            await utf8.decodeStream(request),
          ) as Map<String, Object?>;
          asked.add(body);
          if (body['stream'] == true) {
            request.response.write(_streamed);
          } else {
            request.response.write(_whole);
          }
          await request.response.close();
        });
      client = DeepSeekChatClient(
        apiKey: 'chave-ficticia',
        endpoint: Uri.parse('http://127.0.0.1:${provider.port}/'),
      );
    });
    tearDown(() => provider.close(force: true));

    test('conversa escrita no mais forte, inclusive aos pedaços; falada no '
        'rápido', () async {
      const messages = [ChatMessage.user('quanto sobra?')];
      await client.converse(messages: messages, maxTokens: 10);
      for (final quick in [false, true]) {
        await client.converseStreaming(
          messages: messages,
          maxTokens: 10,
          onText: (_) {},
          quick: quick,
        );
      }

      expect(asked.map((body) => body['model']), [
        AiModels.pro,
        AiModels.pro,
        AiModels.flash,
      ]);
    });

    test('ADR-022 · pedido com imagem vai para o que enxerga', () async {
      await client.converse(
        messages: const [
          ChatMessage.user('leia', images: ['data:image/jpeg;base64,AA==']),
        ],
        maxTokens: 10,
        json: true,
      );

      expect(asked.single['model'], AiModels.flash);
    });

    test('a resposta traz modelo, tokens em cache e o primeiro byte', () async {
      const messages = [ChatMessage.user('oi')];
      final whole = await client.converse(messages: messages, maxTokens: 10);
      final streamed = await client.converseStreaming(
        messages: messages,
        maxTokens: 10,
        onText: (_) {},
      );

      for (final reply in [whole, streamed]) {
        expect(reply.model, AiModels.pro);
        expect(reply.cachedTokens, 64);
        expect(reply.firstByte, isNotNull);
      }
    });
  });

  test('a configuração troca um uso sem mexer nos outros; vazia não vale', () {
    final models = AiModels.fromEnvironment(const {
      'AI_MODEL_CHAT': 'modelo-novo',
      'AI_MODEL_IMAGE': ' ',
    });

    expect(models.chat, 'modelo-novo');
    expect(models.image, AiModels.flash);
    expect(models.spoken, AiModels.flash);
  });

  test('RNF-AI-03 · comprovante que falha até abrir o disjuntor não cala a '
      'conversa', () async {
    late AiPieces pieces;
    final server = await TestApp.start(
      assistant: (store) =>
          (pieces = AiPieces.over(_OnlyTalks(), store)).assistant,
    );
    for (var i = 0; i < 4; i++) {
      final proposal = await pieces.classifier.classify(
        ClassificationRequest(
          text: 'comprovante $i sem nada conhecido',
          categories: const [],
          today: LocalDate(2026, 9, 20),
        ),
      );
      expect(proposal.warnings, contains('E-AI-01'));
    }

    final (status, body) = await server.call(
      'POST',
      '/v1/assistant/ask',
      body: {'message': 'como está o mês?'},
      token: server.token(),
    );

    expect(status, 200);
    expect(body['text'], 'Tudo certo.');
  });
}

/// Uma IA que conversa, mas cai em toda leitura de comprovante.
final class _OnlyTalks extends ChatClient {
  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) async => throw const ChatUnavailable();

  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) async => jujuText('Tudo certo.');
}

const _usage = {
  'prompt_tokens': 100,
  'completion_tokens': 5,
  'prompt_cache_hit_tokens': 64,
};

final String _whole = jsonEncode({
  'choices': [
    {
      'message': {'content': 'Oi.'},
      'finish_reason': 'stop',
    },
  ],
  'usage': _usage,
});

final String _streamed = [
  'data: ${jsonEncode({
    'choices': [
      {
        'delta': {'content': 'Oi.'},
      },
    ],
  })}',
  'data: ${jsonEncode({'choices': <Object?>[], 'usage': _usage})}',
  'data: [DONE]',
  '',
].join('\n\n');
