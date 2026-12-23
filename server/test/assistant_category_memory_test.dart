import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

void main() {
  Map<String, Object?> spend(
    String category, {
    int cents = 1000,
    String place = 'Quitanda da Praça',
    bool said = false,
    String? method,
  }) => {
    'descricao': place,
    'valor_centavos': cents,
    'categoria_id': category,
    if (said) 'categoria_dita': true,
    'forma': ?method,
  };

  Future<RegistryHouse> openWith(List<Map<String, Object?>> spends) =>
      RegistryHouse.open([
        for (final args in spends) ...[
          ask('lancar_despesa', args),
          jujuText('Certo.'),
        ],
      ]);

  LearnedAnswers learnedIn(RegistryHouse house) => LearnedAnswers.of([
    for (final fact in house.book.facts)
      if (fact.type == DeviceFact.merchantLearned)
        LearnedAnswerCodec.decode(fact.payload),
  ]);

  group('RN-1174 · a categoria que a casa já deu ao lugar', () {
    test('o lançamento anterior do mesmo lugar decide, e não a IA', () async {
      final house = await openWith([
        spend('groceries'),
        spend('leisure', cents: 2000, place: 'QUITANDA DA PRACA'),
      ]);
      await house.say('gastei 10 na quitanda');
      await house.say('gastei 20 na quitanda');

      expect(house.book.entries.map((entry) => entry.categoryId), [
        'groceries', 'groceries', //
      ]);
    });

    test('a categoria dita pela pessoa vence a lembrança', () async {
      final house = await openWith([
        spend('groceries'),
        spend('leisure', cents: 2000, said: true),
      ]);
      await house.say('gastei 10 na quitanda');
      await house.say('gastei 20 na quitanda, põe em lazer');

      expect(house.book.entries.last.categoryId, 'leisure');
    });

    test('trocar a categoria pela conversa grava o aprendizado, que vence o '
        'lançamento anterior', () async {
      final house = await openWith([spend('groceries')]);
      await house.say('gastei 10 na quitanda');
      final id = house.book.entries.single.id;
      house.client.replies.addAll([
        ask('mudar_categoria', {'id': id, 'categoria_id': 'leisure'}),
        jujuText('Troquei.'),
        ask('lancar_despesa', spend('groceries', cents: 2000)),
        jujuText('Certo.'),
      ]);
      await house.say('isso foi lazer');
      expect(
        learnedIn(house).forKey(MerchantBrand.keyOf('Quitanda da Praça')),
        isA<LearnedAnswer>()
            .having((answer) => answer.categoryId, 'categoria', 'leisure')
            .having((answer) => answer.aboutPerson, 'de pessoa', isFalse),
      );

      await house.say('gastei 20 na quitanda');
      expect(house.book.entries.last.categoryId, 'leisure');
    });

    test(
      'trocar duas vezes para a mesma categoria não grava de novo',
      () async {
        final house = await openWith([spend('groceries')]);
        await house.say('gastei 10 na quitanda');
        final id = house.book.entries.single.id;
        house.client.replies.addAll([
          for (var i = 0; i < 2; i++) ...[
            ask('mudar_categoria', {'id': id, 'categoria_id': 'leisure'}),
            jujuText('Troquei.'),
          ],
        ]);
        await house.say('isso foi lazer');
        await house.say('isso foi lazer mesmo');

        final facts = house.book.facts.where(
          (fact) => fact.type == DeviceFact.merchantLearned,
        );
        expect(facts, hasLength(1));
      },
    );

    test(
      'a lembrança que o vale não paga dá lugar à categoria da IA',
      () async {
        final house = await openWith([
          spend('leisure'),
          spend('groceries', cents: 2000, method: 'vale'),
        ]);
        await house.say('gastei 10 na quitanda');
        await house.say('gastei 20 no vale na quitanda');

        expect(house.book.entries, hasLength(2));
        expect(house.book.entries.last.categoryId, 'groceries');
      },
    );

    test('lembrança de categoria que não existe mais é ignorada', () async {
      final house = await openWith([spend('groceries')]);
      await house.server.call(
        'POST',
        '/v1/facts',
        body: {
          'id': 'answer-velha',
          'type': DeviceFact.merchantLearned,
          'payload': LearnedAnswerCodec.encode(
            LearnedAnswer(
              key: MerchantBrand.keyOf('Quitanda da Praça'),
              categoryId: 'sumiu',
              definedAt: DateTime.utc(2026, 9),
            ),
          ),
        },
        token: house.server.token(),
      );

      await house.say('gastei 10 na quitanda');

      expect(house.book.entries.single.categoryId, 'groceries');
    });

    test('RN-1107 · nome de pessoa é lembrado como de pessoa', () async {
      final house = await openWith([
        spend('leisure', place: 'Joana Prado Lima'),
      ]);
      await house.say('mandei 10 para a Joana');
      final id = house.book.entries.single.id;
      house.client.replies.addAll([
        ask('mudar_categoria', {'id': id, 'categoria_id': 'groceries'}),
        jujuText('Troquei.'),
      ]);
      await house.say('foi mercado');

      final answer = learnedIn(house)
          .forKey(MerchantBrand.keyOf('Joana Prado Lima'));
      expect(answer!.aboutPerson, isTrue);
    });
  });
}
