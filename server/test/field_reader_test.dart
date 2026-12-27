import 'package:server/src/assistant/proposal/field_reader.dart';
import 'package:server/src/assistant/proposal/proposal_field.dart';
import 'package:server/src/assistant/proposal/proposal_field_kind.dart';
import 'package:test/test.dart';

ProposalField _field(ProposalFieldKind kind) =>
    ProposalField(name: 'x', label: 'X', kind: kind, question: 'Qual?');

void main() {
  group('RN-1203 · a resposta curta ao dado que faltava', () {
    test('o dia, em número ou por extenso', () {
      const said = {
        '10': 10,
        'dia 10': 10,
        'Vence no dia dez.': 10,
        'vinte e cinco': 25,
        'trinta e um': 31,
        'dia três': 3,
        'dia primeiro': 1,
      };
      for (final MapEntry(key: text, value: day) in said.entries) {
        expect(
          FieldReader.read(text, _field(ProposalFieldKind.day)),
          day,
          reason: text,
        );
      }
    });

    test('o que não é só o dia segue para a IA', () {
      for (final text in [
        'dia 40',
        'dia 10 e o limite é 2 mil',
        'fecha 3 e vence 10',
        'não sei',
        'dia 10?',
        'dez ou onze',
        '',
      ]) {
        expect(
          FieldReader.read(text, _field(ProposalFieldKind.day)),
          isNull,
          reason: text,
        );
      }
    });

    test('o valor em reais vira centavos', () {
      final money = _field(ProposalFieldKind.money);
      expect(FieldReader.read('200', money), 20000);
      expect(FieldReader.read(r'R$ 1.250,90', money), 125090);
      expect(FieldReader.read('2 mil', money), 200000);
      expect(FieldReader.read('é 89,90 reais', money), 8990);
      expect(FieldReader.read('200 e vence dia 5', money), isNull);
    });
  });
}
