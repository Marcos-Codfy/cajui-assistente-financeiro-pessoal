import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_role.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_answer.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/claim_check.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:test/test.dart';

import 'support/sample_bodies.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

ChatReply _text(String content) =>
    ChatReply(content: content, promptTokens: 900, completionTokens: 60);

ChatReply _market(int cents) => ChatReply(
  content: '',
  toolCalls: [
    ToolCall(
      id: 'pedido-$cents',
      name: 'lancar_despesa',
      arguments: {
        'descricao': 'Mercado',
        'valor_centavos': cents,
        'categoria_id': 'groceries',
        'forma': 'pix',
      },
    ),
  ],
  promptTokens: 900,
  completionTokens: 30,
);

Future<(TestApp, String)> _server(ToolChatClient client) async {
  final server = await TestApp.start(
    assistant: (store) => AssistantService(
      client: client,
      budget: TokenBudget(store, monthlyLimit: 1000000),
      breaker: CircuitBreaker(),
    ),
  );
  final token = server.token();
  await server.call(
    'POST',
    '/v1/categories',
    body: groceriesBody,
    token: token,
  );
  return (server, token);
}

Future<Map<String, Object?>> _say(
  TestApp server,
  String token,
  String message,
) async {
  final (_, body) = await server.call(
    'POST',
    '/v1/assistant/ask',
    body: {'message': message},
    token: token,
  );
  return body;
}

Future<int> _entries(TestApp server, String token) async {
  final (_, body) = await server.call('GET', '/v1/entries', token: token);
  return (body['entries']! as List).length;
}

void main() {
  group('RN-1156 · a Juju só diz que gravou quando gravou', () {
    test(
      'disse "Lancei" sem gravar: volta ao modelo, que então grava',
      () async {
        final client = ToolChatClient([
          _text(r'Lancei R$ 45,00 no Mercado.'),
          _market(4500),
          _text(r'Lancei R$ 45,00 no Mercado, no Pix.'),
        ]);
        final (server, token) = await _server(client);

        final body = await _say(server, token, 'gastei 45 no mercado');

        expect(await _entries(server, token), 1);
        expect(body['actions'], hasLength(1));
        expect(client.conversations[1].last.content, contains('ferramenta'));
      },
    );

    test('insistiu em dizer sem gravar: a pessoa lê que nada mudou', () async {
      final client = ToolChatClient([_text('Registrei seu salário.')]);
      final (server, token) = await _server(client);

      final body = await _say(server, token, 'recebi o salário');

      expect(body['text'], AssistantAnswer.notSaved.text);
      expect(body['fallback'], isTrue);
      expect(client.conversations, hasLength(2));
    });

    test('perguntada depois, ela pode citar o valor que foi gravado', () async {
      final client = ToolChatClient([
        _market(4500),
        _text('Feito, está no Mercado.'),
        _text(r'Está lançado, sim: R$ 45,00 no Mercado.'),
      ]);
      final (server, token) = await _server(client);
      await _say(server, token, 'lança o mercado');

      final body = await _say(server, token, 'você lançou o mercado?');

      expect(body['text'], startsWith('Está lançado'));
      expect(body['fallback'], isFalse);
    });

    test(
      'a pergunta seguinte leva o que foi gravado, e não só a frase',
      () async {
        final client = ToolChatClient([
          _market(4500),
          _text(r'Lancei R$ 45,00 no Mercado.'),
          _text('De nada.'),
        ]);
        final (server, token) = await _server(client);

        await _say(server, token, 'gastei 45 no mercado');
        await _say(server, token, 'obrigado');

        final talk = client.conversations.last;
        final asked = talk.indexWhere((each) => each.toolCalls.isNotEmpty);
        expect(talk[asked].toolCalls.single.name, 'lancar_despesa');
        expect(talk[asked + 1].role, ChatRole.tool);
        expect(talk[asked + 1].toolCallId, 'pedido-4500');
        expect(talk[asked + 2].content, startsWith('Lancei'));
      },
    );
  });

  group('RN-1156 · o que é dizer que gravou', () {
    for (final said in const [
      r'Lancei R$ 45,00 no Mercado.',
      'Certo. Já registrei seu salário.',
      'Anotado: delivery uma vez por semana.',
      'Paguei a internet, ligando ao lançamento que já existia.',
    ]) {
      test('"$said" é', () => expect(ClaimCheck.isIn(said), isTrue));
    }

    for (final said in const [
      'Não lancei nada ainda.',
      'Lançado em 12/12, foi o maior gasto.',
      'Quando pagar, me diga "paguei a luz".',
      'Já está lançado desde ontem.',
      'Você gastou mais em Mercado.',
      'Registrei certo?',
    ]) {
      test('"$said" não é', () => expect(ClaimCheck.isIn(said), isFalse));
    }
  });

  group('RN-1156 · a frase falada', () {
    test('espera enquanto nada foi gravado, e segura as seguintes', () {
      final out = <String>[];
      final gate = SpokenGate(known: {}, onPiece: out.add)
        ..add('Certo. Lancei o mercado. Mais alguma coisa? ')
        ..endRound(answered: true);

      expect(out, ['Certo.']);
      expect(gate.isClosed, isFalse);
    });

    test('sai depois de gravar', () {
      final out = <String>[];
      SpokenGate(known: {}, onPiece: out.add)
        ..add('Lancei o mercado. ')
        ..endRound(answered: false)
        ..recordWrite()
        ..add('Lancei o mercado. ')
        ..endRound(answered: true);

      expect(out, ['Lancei o mercado.']);
    });
  });
}
