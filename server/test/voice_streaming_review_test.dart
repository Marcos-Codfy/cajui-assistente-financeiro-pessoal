import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/circuit_breaker.dart';
import 'package:server/src/ai/token_budget.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/assistant/spoken_gate.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

/// Os achados da revisão de 07/12/2026 sobre a resposta aos pedaços
/// (BL-138): valor com marcação ou sem "R$" passa pela conferência
/// (RN-943), a quebra depois de "R$" não separa o valor, e a frase de uma
/// rodada com ferramenta avisa o recomeço.
void main() {
  test(r'RN-943 · valor em negrito ("R$ **123,45**") é conferido como '
      'qualquer outro', () {
    final out = <String>[];
    final gate = SpokenGate(known: {}, onPiece: out.add)
      ..add(r'Sobram R$ **123,45**. ')
      ..endRound(answered: true);

    expect(out, isEmpty);
    expect(gate.isClosed, isTrue);
  });

  test('RN-943 · valor escrito como "123 reais" também é conferido', () {
    final out = <String>[];
    SpokenGate(known: {12000}, onPiece: out.add)
      ..add('A renda é 120 reais. Sobram 123 reais. ')
      ..endRound(answered: true);

    expect(out, ['A renda é 120 reais.']);
  });

  test(r'a quebra de linha logo depois de "R$" não separa o valor dele', () {
    final out = <String>[];
    SpokenGate(known: {}, onPiece: out.add)
      ..add('Gastou R\$\n999,99 no mercado. ')
      ..endRound(answered: true);

    expect(out, isEmpty);
  });

  test('frase de uma rodada que pediu ferramenta avisa o recomeço', () {
    final out = <String>[];
    var resets = 0;
    SpokenGate(known: {}, onPiece: out.add, onReset: () => resets++)
      ..add('Vou conferir. ')
      ..endRound(answered: false)
      ..add('Tudo certo com o mês. ')
      ..endRound(answered: true);

    expect(out, ['Vou conferir.', 'Tudo certo com o mês.']);
    expect(resets, 1);
  });

  test('depois da confirmação, a frase que a IA repete a cada rodada sai uma '
      'vez só', () {
    final out = <String>[];
    final gate = SpokenGate(known: {}, onPiece: out.add)
      ..recordWrite()
      ..tell('Corrigi: Pizzaria.')
      ..add('Lazer subiu no mês. ')
      ..endRound(answered: false)
      ..add('Lazer subiu no mês. Delivery caiu. ')
      ..endRound(answered: true);

    expect(out, [
      'Corrigi: Pizzaria.',
      'Lazer subiu no mês.',
      'Delivery caiu.',
    ]);
    expect(gate.told, out.join(' '));
  });

  test('a rota manda o recomeço como linha própria', () async {
    final client = ToolChatClient([
      const ChatReply(
        content: 'Vou conferir. ',
        toolCalls: [
          ToolCall(
            id: 'c1',
            name: AssistantToolCatalog.listEntries,
            arguments: {},
          ),
        ],
        promptTokens: 1,
        completionTokens: 1,
      ),
      jujuText('Tudo certo com o mês.'),
    ]);
    final server = await TestApp.start(
      assistant: (store) => AssistantService(
        client: client,
        budget: TokenBudget(store, monthlyLimit: 1000000),
        breaker: CircuitBreaker(),
      ),
    );
    final (_, _, lines) = await server.callLines(
      '/v1/assistant/ask',
      body: {'message': 'como está o mês?', 'stream': true},
      token: server.token(),
    );

    expect(lines.take(3), [
      {'piece': 'Vou conferir.'},
      {'reset': true},
      {'piece': 'Tudo certo com o mês.'},
    ]);
    expect(lines.last, contains('answer'));
  });
}
