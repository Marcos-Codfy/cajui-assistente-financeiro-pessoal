import 'package:api_contract/api_contract.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/mode_house.dart';

const _simple = 'quantos cartões eu tenho?';

void main() {
  group('RN-1211 · quem respondeu', () {
    test('o Inteligente conta qual modelo escreveu', () async {
      final (_, simple, _) = await askedIn(
        [modelText('Um.')],
        _simple,
        mode: JujuMode.smart,
      );
      final (_, risen, _) = await askedIn(
        [jujuCall('pensar_melhor', {}), modelText('Quite antes.')],
        _simple,
        mode: JujuMode.smart,
      );
      expect(simple['modelo'], 'flash');
      expect(risen['modelo'], 'pro');
    });

    test('nos outros modos, e sem um modelo de verdade, nada é dito', () async {
      final (_, fixed, _) = await askedIn(
        [modelText('Um.')],
        _simple,
        mode: JujuMode.pro,
      );
      final (_, rules, _) = await askedIn(
        [jujuText('Um.')],
        _simple,
        mode: JujuMode.smart,
      );
      expect(fixed.containsKey('modelo'), isFalse);
      expect(rules.containsKey('modelo'), isFalse);
    });
  });

  group('RN-1206 · trocar o modo pela conversa', () {
    final call = jujuCall('mudar_ajuste', {
      'ajuste': 'modelo_da_voz',
      'valor': 'inteligente',
    });

    test('leva a peça do ajuste, e o app a aplica', () async {
      final (_, body, _) = await askedIn(
        [call],
        'escolhe você o modo',
        mode: JujuMode.pro,
      );
      expect(body['pecas'], [
        const SettingPiece(AppSetting.voiceMode, 'inteligente').toJson(),
      ]);
      expect(body['text'], startsWith('Pronto, na conversa por voz'));
    });

    test('o app de antes não ouve que o modo mudou', () async {
      final (house, body, _) = await askedIn([
        call,
        modelText('Isso fica em Ajustes.'),
      ], 'escolhe você o modo');
      expect(body.containsKey('pecas'), isFalse);
      final setting = house.client.offered.first.singleWhere(
        (tool) => tool.name == 'mudar_ajuste',
      );
      expect('${setting.toJson()}', isNot(contains('modelo_d')));
    });

    test('todo modo tem o valor de ajuste correspondente', () {
      final modes = [for (final mode in JujuMode.values) mode.wire];
      expect(AppSetting.chatMode.options, modes);
      expect(AppSetting.voiceMode.options, modes);
    });
  });
}
