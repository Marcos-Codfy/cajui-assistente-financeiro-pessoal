import 'package:server/src/ai/tool_call.dart';
import 'package:test/test.dart';

import 'support/registry_house.dart';

ToolCall _card(String name, {int? closes, int? due}) => ToolCall(
  id: 'c-$name',
  name: 'cadastrar_cartao',
  arguments: {'nome': name, 'dia_fechamento': ?closes, 'dia_vencimento': ?due},
);

List<Map<Object?, Object?>> _all(Map<String, Object?> body) =>
    (body['propostas']! as List).cast();

void main() {
  group('RN-1204 · vários de uma vez', () {
    List<ToolCall> three() => [
      _card('Jabuti', closes: 3, due: 10),
      _card('Arara', closes: 5, due: 12),
      _card('Tatu', closes: 7, due: 14),
    ];

    test('os três viram um conjunto, e um sim guarda todos', () async {
      final house = await RegistryHouse.open([jujuBoth(three())]);

      final body = await house.say('cadastra os três', draws: true);
      expect(_all(body), hasLength(3));
      expect(body['text'], contains('Jabuti, Arara e Tatu'));
      expect(body['text'], endsWith('Posso guardar tudo?'));

      final done = await house.say('sim');
      expect(done['text'], 'Pronto, guardei: Jabuti, Arara e Tatu.');
      expect(done['actions'], hasLength(3));
      expect(house.cards, hasLength(4));
    });

    test('o toque num deles guarda só ele, e os outros esperam', () async {
      final house = await RegistryHouse.open([jujuBoth(three())]);
      final body = await house.say('cadastra os três', draws: true);
      final arara = '${_all(body)[1]['id']}';

      final one = await house.say('sim', proposalId: arara);
      expect(house.cards.map((card) => card.name), ['Cartão Ipê', 'Arara']);
      expect(_all(one), hasLength(2));

      // O segundo toque no mesmo não grava de novo nem leva os outros.
      final again = await house.say('sim', proposalId: arara);
      expect(again['text'], contains('já foi feito'));
      expect(house.cards, hasLength(2));

      await house.say('sim');
      expect(house.cards, hasLength(4));
    });

    test('tirar um da lista não tira os outros', () async {
      final house = await RegistryHouse.open([jujuBoth(three())]);
      final body = await house.say('cadastra os três', draws: true);

      final left = await house.say('não', proposalId: '${_all(body)[0]['id']}');
      expect(_all(left), hasLength(2));
      await house.say('sim', proposalId: '${left['lote']}');

      expect(house.cards.map((card) => card.name), [
        'Cartão Ipê',
        'Arara',
        'Tatu',
      ]);
    });

    test('falta um dado num deles: nenhum é gravado até completar', () async {
      final house = await RegistryHouse.open([
        jujuBoth([three().first, _card('Arara', closes: 5)]),
      ]);
      final body = await house.say('cadastra os dois', draws: true);
      final before = house.written;
      expect(body['text'], endsWith('Arara: em que dia a fatura vence?'));

      await house.say('sim');
      expect(house.written, before);

      await house.say('dia 12');
      await house.say('sim');
      expect(house.cards, hasLength(3));
    });

    test('a correção pela IA muda só o que ela refez', () async {
      final house = await RegistryHouse.open([
        jujuBoth(three()),
        jujuBoth([_card('Arara', closes: 5, due: 20)]),
      ]);
      await house.say('cadastra os três', draws: true);

      final fixed = await house.say('o Arara vence dia 20, tá?', draws: true);
      expect(_all(fixed), hasLength(3));

      await house.say('sim');
      final arara = house.cards.firstWhere((card) => card.name == 'Arara');
      expect(arara.dueDay, 20);
      expect(house.cards, hasLength(4));
    });

    test(
      'dois iguais no mesmo pedido: o segundo é recusado, e a pessoa sabe',
      () async {
        final house = await RegistryHouse.open([
          jujuBoth([three().first, three().first, three().last]),
        ]);
        await house.say('cadastra', draws: true);

        final body = await house.say('sim');

        expect(house.cards, hasLength(3));
        expect(body['text'], contains('Não gravei Jabuti'));
      },
    );

    test('um que já existe não some calado', () async {
      final house = await RegistryHouse.open([
        jujuBoth([three().first, _card('Cartão Ipê', closes: 1, due: 8)]),
      ]);

      final body = await house.say('cadastra os dois', draws: true);

      expect(_all(body), hasLength(1));
      expect(body['text'], contains('Cartão Ipê já está no cadastro.'));
    });

    test(
      'dois toques ao mesmo tempo em "Guardar tudo" gravam uma vez',
      () async {
        final house = await RegistryHouse.open([jujuBoth(three())]);
        final body = await house.say('cadastra os três', draws: true);
        final all = '${body['lote']}';

        await Future.wait([
          house.say('sim', proposalId: all),
          house.say('sim', proposalId: all),
        ]);

        expect(house.cards, hasLength(4));
      },
    );

    test('o app de ontem mostra uma por vez, e só ela é gravada', () async {
      final house = await RegistryHouse.open([jujuBoth(three())]);

      final body = await house.say('cadastra os três');
      expect(body['text'], startsWith('Vamos uma coisa de cada vez.'));

      await house.say('sim');
      expect(house.cards, hasLength(2));
    });
  });
}
