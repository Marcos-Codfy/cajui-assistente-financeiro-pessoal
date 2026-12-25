import 'package:server/src/ai/tool_call.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

ToolCall _card(String name, {int? closes, int? due}) => ToolCall(
  id: 'c-$name',
  name: 'cadastrar_cartao',
  arguments: {'nome': name, 'dia_fechamento': ?closes, 'dia_vencimento': ?due},
);

List<Map<Object?, Object?>> _all(Map<String, Object?> body) =>
    (body['propostas']! as List).cast();

Map<Object?, Object?> _only(Map<String, Object?> body) => _all(body).single;

void main() {
  group('RN-1202 · a ficha que se completa com um toque', () {
    test('falta um dado: a proposta vem com o que se sabe e pergunta só o que '
        'falta', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', {'nome': 'Jabuti', 'dia_fechamento': 3}),
      ]);

      final body = await house.say('cadastra o Jabuti, fecha 3', draws: true);

      expect(body['text'], 'Jabuti. Em que dia a fatura vence?');
      expect(_only(body)['faltando'], ['dia_vencimento']);
      final labels = [
        for (final line in _only(body)['linhas']! as List)
          (line as Map)['rotulo'],
      ];
      expect(labels, containsAll(['Nome', 'Fechamento']));
      expect(labels, isNot(contains('Vencimento')));
      expect(house.client.conversations, hasLength(1));
    });

    test('o toque completa sem a IA e sem gravar, e o sim grava', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', {'nome': 'Jabuti', 'dia_fechamento': 3}),
      ]);
      final first = await house.say('cadastra o Jabuti', draws: true);
      final before = house.written;

      final full = await house.fill(_only(first)['id'], {'dia_vencimento': 10});

      expect(house.written, before);
      expect(_only(full)['id'], _only(first)['id']);
      expect(_only(full)['faltando'], isEmpty);
      expect(full['text'], endsWith('Posso guardar?'));

      await house.say('sim', proposalId: '${_only(full)['id']}');
      expect((house.cards.last.closingDay, house.cards.last.dueDay), (3, 10));
      expect(house.client.conversations, hasLength(1));
    });

    test('o toque num campo pronto corrige', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3, due: 10)]),
      ]);
      final first = await house.say('cadastra o Jabuti', draws: true);

      await house.fill(_only(first)['id'], {'dia_vencimento': 12});
      await house.say('sim');

      expect(house.cards.last.dueDay, 12);
    });

    test('com um dado faltando, o sim não grava e a pergunta volta', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3)]),
      ]);
      await house.say('cadastra o Jabuti', draws: true);
      final before = house.written;

      final body = await house.say('sim');

      expect(house.written, before);
      expect(body['text'], contains('nada foi gravado'));
      expect(body['text'], endsWith('Em que dia a fatura vence?'));
    });

    test('"dia dez", dito em seguida, completa sem a IA', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3)]),
      ]);
      await house.say('cadastra o Jabuti', draws: true, voice: true);

      final body = await house.say('dia dez', voice: true);
      await house.say('sim', voice: true);

      expect(body['text'], contains('vence no dia 10'));
      expect(house.cards.last.dueDay, 10);
      expect(house.client.conversations, hasLength(1));
    });

    test('valor que não cabe não entra, e a ficha continua aberta', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3)]),
      ]);
      final id = _only(await house.say('cadastra o Jabuti', draws: true))['id'];

      for (final wrong in <Map<String, Object?>>[
        {'dia_vencimento': 40},
        {'dia_vencimento': 'dez'},
        {'id': 'outro'},
        {},
      ]) {
        final body = await house.fill(id, wrong);
        expect(_only(body)['faltando'], ['dia_vencimento'], reason: '$wrong');
      }
    });

    test('a ficha é da conversa: outro aparelho não a completa', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3)]),
      ]);
      final id = _only(await house.say('cadastra o Jabuti', draws: true))['id'];

      final body = await house.fill(id, {
        'dia_vencimento': 10,
      }, device: 'tablet');

      expect(body.containsKey('propostas'), isFalse);
      expect(body['text'], contains('já não vale'));
    });

    test(
      'nome repetido é recusado antes de a pessoa preencher o resto',
      () async {
        final house = await RegistryHouse.open([
          jujuBoth([_card('Cartão Ipê')]),
          jujuText('Você já tem esse cartão.'),
        ]);

        final body = await house.say('cadastra o Ipê', draws: true);

        expect(body.containsKey('propostas'), isFalse);
        expect(house.lastToolResult, contains('já existe'));
      },
    );

    test('a parcela sem total não mostra uma conta inventada', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_parcela', {
          'descricao': 'TV',
          'cartao_id': 'card-ipe',
          'valor_parcela_centavos': 20000,
        }),
      ]);

      final body = await house.say('cadastra a parcela da TV', draws: true);

      expect(_only(body)['faltando'], ['total_parcelas', 'parcelas_pagas']);
      expect('${_only(body)['linhas']}', isNot(contains('480')));
    });

    test('o app de ontem continua com a recusa e a pergunta da IA', () async {
      final house = await RegistryHouse.open([
        jujuBoth([_card('Jabuti', closes: 3)]),
        jujuText('Em que dia vence?'),
      ]);

      final body = await house.say('cadastra o Jabuti');

      expect(body['text'], 'Em que dia vence?');
      expect(body.containsKey('proposta'), isFalse);
    });
  });
}
