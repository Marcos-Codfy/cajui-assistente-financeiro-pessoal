import 'dart:convert';

import 'package:test/test.dart';

import 'support/ask_house.dart';
import 'support/juju_house.dart';
import 'support/tool_chat_client.dart';

void main() {
  test('RNF-SEC-12 · cada pergunta deixa uma linha de medidas, sem nada do '
      'que foi dito', () async {
    final server = await askHouse(
      ToolChatClient([
        jujuCall('lancar_despesa', askBakery),
        jujuText('Lancei na Padaria.'),
      ]),
    );
    await server.callLines(
      askPath,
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
