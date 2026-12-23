import 'dart:convert';

import 'package:server/src/ai/chat_stream_reader.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/assistant_stream.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

/// BL-138 · a resposta da Juju aos pedaços: o texto sai frase a frase
/// enquanto a IA escreve, e nenhuma frase com valor sem origem sai (RN-943).
void main() {
  group('leitor do fluxo da DeepSeek', () {
    String data(Map<String, Object?> json) => 'data: ${jsonEncode(json)}';
    Map<String, Object?> delta(Map<String, Object?> delta, [String? finish]) =>
        {
          'choices': [
            {'delta': delta, 'finish_reason': finish},
          ],
        };

    test('o texto sai pedaço a pedaço e chega inteiro no fim', () {
      final seen = <String>[];
      final reader = ChatStreamReader(seen.add)
        ..line(data(delta({'content': 'Sobram '})))
        ..line('')
        ..line(data(delta({'content': 'mil reais.'}, 'stop')))
        ..line(
          data({
            'choices': <Object?>[],
            'usage': {'prompt_tokens': 900, 'completion_tokens': 12},
          }),
        )
        ..line('data: [DONE]');
      final reply = reader.reply();

      expect(seen, ['Sobram ', 'mil reais.']);
      expect(reply.content, 'Sobram mil reais.');
      expect(reply.totalTokens, 912);
      expect(reply.wantsTools, isFalse);
    });

    test('o pedido de ferramenta em pedaços vira um pedido inteiro, e não '
        'passa pelo texto', () {
      final seen = <String>[];
      final reader = ChatStreamReader(seen.add)
        ..line(
          data(
            delta({
              'tool_calls': [
                {
                  'index': 0,
                  'id': 'c1',
                  'function': {'name': 'lancar_despesa', 'arguments': '{"va'},
                },
              ],
            }),
          ),
        )
        ..line(
          data(
            delta({
              'tool_calls': [
                {
                  'index': 0,
                  'function': {'arguments': 'lor_centavos":1200}'},
                },
              ],
            }, 'tool_calls'),
          ),
        )
        ..line('data: [DONE]');
      final reply = reader.reply();

      expect(seen, isEmpty);
      expect(reply.toolCalls.single.name, 'lancar_despesa');
      expect(reply.toolCalls.single.arguments, {'valor_centavos': 1200});
    });

    test('fluxo cortado antes do fim é falha, e não resposta pela metade', () {
      final reader = ChatStreamReader((_) {})
        ..line(data(delta({'content': 'Sobram'})));

      expect(reader.reply, throwsA(isA<ChatUnavailable>()));
      expect(() => reader.line('data: {lixo'), throwsA(isA<ChatUnavailable>()));
    });

    test('resposta cortada pelo teto de tokens fica marcada', () {
      final reader = ChatStreamReader((_) {})
        ..line(data(delta({'content': 'Sobram'}, 'length')))
        ..line('data: [DONE]');

      expect(reader.reply().truncated, isTrue);
    });
  });

  group('porta das frases', () {
    test('a frase só sai inteira, e o valor com ponto de milhar não a '
        'corta', () {
      final out = <String>[];
      SpokenGate(known: {124050}, onPiece: out.add)
        ..add(r'Sobram R$ 1.2')
        ..add('40,50 neste mês. Os ');

      expect(out, [r'Sobram R$ 1.240,50 neste mês.']);
    });

    test('o resto sem ponto final sai quando a resposta acaba; se a rodada '
        'pediu ferramenta, não', () {
      final answered = <String>[];
      SpokenGate(known: {}, onPiece: answered.add)
        ..add('Você gastou pouco. Mais alguma')
        ..endRound(answered: true);
      final tools = <String>[];
      SpokenGate(known: {}, onPiece: tools.add)
        ..add('Vou ver os lançamentos')
        ..endRound(answered: false);

      expect(answered, ['Você gastou pouco.', 'Mais alguma']);
      expect(tools, isEmpty);
    });

    test('RN-943 · a frase com valor sem origem não sai, e fecha a porta '
        'para o resto', () {
      final out = <String>[];
      final gate = SpokenGate(known: {120000}, onPiece: out.add)
        ..add(r'A renda é R$ 1.200,00. ')
        ..add(r'Sobram R$ 123,45. ')
        ..add(r'A renda é R$ 1.200,00.')
        ..endRound(answered: true);

      expect(out, [r'A renda é R$ 1.200,00.']);
      expect(gate.isClosed, isTrue);
    });

    test('a marcação de negrito sai antes de a frase ir', () {
      final out = <String>[];
      SpokenGate(known: {}, onPiece: out.add)
        ..add('**Tudo certo** com o mês.\n')
        ..endRound(answered: true);

      expect(out, ['Tudo certo com o mês.']);
    });
  });

  group('rota aos pedaços', () {
    Future<List<Map<String, Object?>>> streamed(ToolChatClient client) async {
      final server = await TestApp.start(
        assistant: (store) => AssistantService(
          client: client,
          budget: TokenBudget(store, monthlyLimit: 1000000),
          breaker: CircuitBreaker(),
        ),
      );
      final (status, type, lines) = await server.callLines(
        '/v1/assistant/ask',
        body: {'message': 'quanto sobra?', 'voice': true, 'stream': true},
        token: server.token(),
      );
      expect(status, 200);
      expect(type, startsWith('application/x-ndjson'));
      return lines;
    }

    test(
      'as frases saem antes da resposta inteira, que vem por último',
      () async {
        final lines = await streamed(
          ToolChatClient([jujuText('Tudo certo com o mês. Nada vence hoje.')]),
        );

        expect(lines, [
          {'piece': 'Tudo certo com o mês.'},
          {'piece': 'Nada vence hoje.'},
          isA<Map<String, Object?>>().having(
            (last) => (last['answer']! as Map)['text'],
            'texto',
            'Tudo certo com o mês. Nada vence hoje.',
          ),
        ]);
      },
    );

    test('a resposta falada pede o modelo rápido; a escrita, não', () async {
      final client = ToolChatClient([jujuText('Tudo certo com o mês.')]);
      await streamed(client);
      expect(client.quickModes, [true]);

      final written = ToolChatClient([jujuText('Tudo certo com o mês.')]);
      final server = await TestApp.start(
        assistant: (store) => AssistantService(
          client: written,
          budget: TokenBudget(store, monthlyLimit: 1000000),
          breaker: CircuitBreaker(),
        ),
      );
      await server.call(
        'POST',
        '/v1/assistant/ask',
        body: {'message': 'quanto sobra?'},
        token: server.token(),
      );
      expect(written.quickModes, isEmpty);
      expect(written.conversations, hasLength(1));
    });

    test('RN-943 · o valor sem origem não sai aos pedaços; a resposta '
        'corrigida vem inteira no fim', () async {
      final lines = await streamed(
        ToolChatClient([
          jujuText(r'Tudo certo. Sobram R$ 123,45.'),
          jujuText('Tudo certo com o mês.'),
        ]),
      );

      expect(lines.first, {'piece': 'Tudo certo.'});
      expect(lines.where((line) => line.containsKey('piece')), hasLength(1));
      expect((lines.last['answer']! as Map)['text'], 'Tudo certo com o mês.');
    });

    test('a IA fora do ar chega como a última linha, com o erro do '
        'catálogo', () async {
      final lines = await streamed(ToolChatClient([], failWith: true));

      expect(lines, hasLength(1));
      expect((lines.single['error']! as Map)['code'], 'E-AI-01');
    });

    test('o tipo de conteúdo fica fora do que o proxy comprime', () {
      expect(
        AssistantStream.contentType,
        isNot(startsWith('application/json')),
      );
      expect(AssistantStream.contentType, isNot(startsWith('text/')));
    });
  });
}
