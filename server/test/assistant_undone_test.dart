import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_role.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

/// O que a IA leu entre a conversa e a última pergunta, sobre o que mudou no
/// app; `null` quando nada.
String? _told(RegistryHouse house) {
  final before = [
    for (final message in house.client.conversations.last)
      if (message.role == ChatRole.user) message.content,
  ];
  final changes = before.where(
    (text) => text.startsWith('Desfiz') || text.startsWith('Devolvi'),
  );
  if (changes.isEmpty) return null;
  // Vem depois de tudo o que foi dito, e só a pergunta vem depois dele.
  expect(before.reversed.elementAt(1), changes.last);
  return changes.single;
}

Map<String, Object?> _actionOf(Map<String, Object?> body) =>
    ((body['actions']! as List).single as Map).cast();

Future<void> _call(
  RegistryHouse house,
  String method,
  String path, [
  Map<String, Object?>? body,
]) async {
  final (status, answer) = await house.server.call(
    method,
    path,
    body: body,
    token: house.server.token(),
  );
  expect(status, lessThan(300), reason: '$answer');
}

Future<void> _keep(RegistryHouse house, MoneyFact fact) =>
    _call(house, 'POST', '/v1/facts', {
      'id': fact.id,
      'type': MoneyFactCodec.typeOf(fact),
      'payload': MoneyFactCodec.encode(fact),
    });

ItemRetired _retired(RetiredKind kind, String id, {bool isRestored = false}) =>
    ItemRetired(
      kind: kind,
      itemId: id,
      definedAt: DateTime.utc(2026, 9, 21),
      isRestored: isRestored,
    );

final ChatReply _snack = ask('lancar_despesa', {
  'valor_centavos': 3000,
  'categoria_id': 'leisure',
  'descricao': 'Lanche',
});

const Map<String, Object?> _card = {
  'nome': 'Cartão Arara',
  'dia_fechamento': 3,
  'dia_vencimento': 9,
};

void main() {
  group('RN-1178 · o que a pessoa desfez no app sai da conversa', () {
    test('gasto desfeito entra na conversa com id e valor, logo antes '
        'da pergunta', () async {
      final house = await RegistryHouse.open([
        _snack,
        jujuText(r'Lancei R$ 30,00 de lanche.'),
        jujuText('Certo.'),
      ]);
      final id = _actionOf(await house.say('gastei 30 no lanche'))['id'];
      await _call(house, 'DELETE', '/v1/entries/$id');

      await house.say('e agora?');

      expect(
        _told(house),
        allOf(contains('Lanche'), contains('$id'), contains(r'R$ 30,00')),
      );
    });

    test('nada desfeito, nada a contar', () async {
      final house = await RegistryHouse.open([
        _snack,
        jujuText(r'Lancei R$ 30,00 de lanche.'),
        jujuText('Certo.'),
      ]);
      await house.say('gastei 30 no lanche');
      expect(_told(house), isNull);
      await house.say('e agora?');
      expect(_told(house), isNull);
    });

    test('de dois gastos de mesmo nome, só o desfeito entra', () async {
      final house = await RegistryHouse.open([
        _snack,
        jujuText('Lancei.'),
        ask('lancar_despesa', {
          'valor_centavos': 2000,
          'categoria_id': 'leisure',
          'descricao': 'Lanche',
        }),
        jujuText('Lancei.'),
        jujuText('Certo.'),
      ]);
      final first = _actionOf(await house.say('gastei 30 no lanche'))['id'];
      final second = _actionOf(await house.say('mais 20 no lanche'))['id'];
      await _call(house, 'DELETE', '/v1/entries/$first');

      await house.say('e agora?');

      expect(
        _told(house),
        allOf(contains('$first'), isNot(contains('$second'))),
      );
    });

    test('cartão confirmado e desfeito entra; devolvido, já não '
        'entra', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_cartao', _card),
        jujuText('Certo.'),
      ]);
      await house.say('cadastra o Arara');
      final id = '${_actionOf(await house.say('sim'))['id']}';
      await _keep(house, _retired(RetiredKind.card, id));

      await house.say('quais cartões eu tenho?');
      expect(_told(house), contains('Cartão Arara'));

      await _keep(
        house,
        ItemRetired(
          kind: RetiredKind.card,
          itemId: id,
          definedAt: DateTime.utc(2026, 9, 22),
          isRestored: true,
        ),
      );
      await house.say('e agora?');
      expect(_told(house), isNull);
    });

    test('dívida apagada na conversa e devolvida no app: a IA fica '
        'sabendo que ela voltou', () async {
      final house = await RegistryHouse.open([
        ask('apagar_cadastro', {'tipo': 'divida', 'id': 'debt-1'}),
        jujuText('Certo.'),
      ]);
      await house.say('apaga a dívida do banco');
      await house.say('sim');
      await house.say('ok');
      expect(_told(house), isNull);

      await _keep(
        house,
        _retired(RetiredKind.debt, 'debt-1', isRestored: true),
      );
      await house.say('ainda devo?');

      expect(
        _told(house),
        allOf(
          contains('Devolvi ao cadastro'),
          contains('Banco do bairro'),
          isNot(contains('Desfiz')),
        ),
      );
    });

    test('anotação encerrada e dinheiro devolvido da meta entram; a meta, '
        'que continua aberta, não', () async {
      final house = await RegistryHouse.open([
        ask('anotar', {'tipo': 'lembranca', 'texto': 'Recebo no dia 5'}),
        jujuText('Anotado.'),
        ask('definir_meta', {'nome': 'Viagem', 'valor_centavos': 60000}),
        jujuText('Certo.'),
      ]);
      final note = '${_actionOf(await house.say('lembra disso'))['id']}';
      final goal = '${_actionOf(await house.say('quero juntar'))['id']}';
      house.client.replies.addAll([
        ask('guardar_na_meta', {'meta_id': goal, 'valor_centavos': 10000}),
        jujuText('Guardado.'),
        jujuText('Certo.'),
      ]);
      final saved = '${_actionOf(await house.say('guardei 100'))['id']}';
      final money = house.finances.money;
      final later = DateTime.utc(2026, 9, 21);
      await _keep(house, CoachNoted(money.openNotes.single.closed(later)));
      await _keep(
        house,
        GoalMoved(
          GoalDeposit(
            id: 'undo-$saved',
            goalId: goal,
            amount: const Money.fromCents(-10000),
            on: LocalDate(2026, 9, 20),
          ),
        ),
      );

      await house.say('e agora?');

      expect(
        _told(house),
        allOf(contains(note), contains(saved), isNot(contains('Meta Viagem'))),
      );
    });

    test('outro aparelho, com outra conversa, não fica sabendo', () async {
      final house = await RegistryHouse.open([
        _snack,
        jujuText('Lancei.'),
        jujuText('Certo.'),
      ]);
      final id = _actionOf(await house.say('gastei 30 no lanche'))['id'];
      await _call(house, 'DELETE', '/v1/entries/$id');

      await house.say('oi', device: 'outro');

      expect(_told(house), isNull);
    });
  });
}
