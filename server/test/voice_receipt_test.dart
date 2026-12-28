import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_role.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/write_receipt.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/sample_bodies.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

/// RN-1157 · na conversa por voz, quem confirma a gravação é o servidor, na
/// hora, sem esperar a segunda chamada à IA.
void main() {
  final market = jujuCall('lancar_despesa', {
    'descricao': 'Mercado',
    'valor_centavos': 4500,
    'categoria_id': 'groceries',
    'forma': 'pix',
  });
  const receipt = r'Lancei R$ 45,00: Mercado.';

  Future<(TestApp, String)> house(ToolChatClient client) async {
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

  Future<(List<String>, Map<String, Object?>, int)> talk(
    ToolChatClient client, {
    bool voice = true,
  }) async {
    final (server, token) = await house(client);
    final (_, _, lines) = await server.callLines(
      '/v1/assistant/ask',
      body: {
        'message': 'gastei 45 no mercado no pix',
        'voice': voice,
        'stream': true,
      },
      token: token,
    );
    return (
      [
        for (final line in lines)
          if (line['piece'] case final String piece) piece,
      ],
      (lines.last['answer']! as Map).cast<String, Object?>(),
      lines.where((line) => line.containsKey('reset')).length,
    );
  }

  ToolChatClient saying(List<ChatReply> after) =>
      ToolChatClient([market, ...after]);

  test('a confirmação sai antes de a IA voltar, e o que ela acrescenta vem '
      'depois', () async {
    final client = saying([jujuText('O mês segue tranquilo.')]);
    final (pieces, answer, resets) = await talk(client);

    expect(pieces, [receipt, 'O mês segue tranquilo.']);
    expect(answer['text'], '$receipt O mês segue tranquilo.');
    expect(answer['actions'], hasLength(1));
    expect(resets, 0);
    final result = client.conversations.last.last;
    expect(result.role, ChatRole.tool);
    expect(result.content, contains('ja_falado'));
  });

  test('a IA repetir a confirmação, ou dizer só "ok", não é falado', () async {
    for (final said in [r'Lancei R$ 45,00 no Mercado.', 'ok', 'Ok.']) {
      final (pieces, answer, _) = await talk(saying([jujuText(said)]));
      expect(pieces, [receipt], reason: said);
      expect(answer['text'], receipt, reason: said);
    }
  });

  test('a IA tropeçar depois de gravar deixa a confirmação, e não "não '
      'consegui redigir"', () async {
    final (pieces, answer, _) = await talk(
      saying([jujuText(r'Sobram R$ 123,45.')]),
    );

    expect(pieces, [receipt]);
    expect(answer['text'], receipt);
    expect(answer['fallback'], isFalse);
  });

  test('a resposta refeita entra depois da confirmação, uma vez só', () async {
    final (_, answer, _) = await talk(
      saying([
        jujuText(r'Sobram R$ 123,45.'),
        jujuText('O mês segue tranquilo.'),
      ]),
    );

    expect(answer['text'], '$receipt O mês segue tranquilo.');
  });

  test('a resposta refeita não confirma de novo o que já se ouviu', () async {
    final (_, answer, _) = await talk(
      saying([
        jujuText(r'Sobram R$ 123,45.'),
        jujuText(r'Lancei R$ 45,00 de mercado no pix. O mês segue tranquilo.'),
      ]),
    );

    expect(answer['text'], '$receipt O mês segue tranquilo.');
  });

  test('na escrita, a frase continua sendo a da IA', () async {
    final (pieces, answer, _) = await talk(
      saying([jujuText(r'Lancei R$ 45,00 no Mercado.')]),
      voice: false,
    );

    expect(pieces, [r'Lancei R$ 45,00 no Mercado.']);
    expect(answer['text'], r'Lancei R$ 45,00 no Mercado.');
  });

  test('a anotação sai com um ponto final só, e sem valor', () {
    String note(String text) => WriteReceipt.of(
      AssistantAction.told(kind: 'note', id: 'n', label: text, amountCents: 0),
    );

    expect(note('delivery uma vez por semana'), endsWith('por semana.'));
    expect(note('delivery uma vez.'), 'Anotei: delivery uma vez.');
  });
}
