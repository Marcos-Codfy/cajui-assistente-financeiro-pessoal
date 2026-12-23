import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_chat_client.dart';
import 'package:test/test.dart';

import 'support/registry_house.dart';

/// O cadastro pela Juju de demonstração, com as ferramentas, a proposta e o
/// "sim" de produção.
void main() {
  Future<RegistryHouse> demo() =>
      RegistryHouse.open(const [], demo: DemoChatClient());

  /// Diz [phrase], confere que nada foi gravado antes do sim, e confirma.
  Future<RegistryHouse> agreed(String phrase, {RegistryHouse? on}) async {
    final house = on ?? await demo();
    final before = house.written;
    final asked = await house.say(phrase);
    expect(asked['proposta'], isNotNull, reason: '$phrase: ${asked['text']}');
    expect(house.written, before);
    await house.say('sim');
    expect(house.written, greaterThan(before));
    return house;
  }

  group('RN-1170 · a demonstração cuida do cadastro com o mesmo sim', () {
    test('cartão: guardar com limite, corrigir, apagar e devolver', () async {
      final house = await agreed(
        'juju, guarda o cartão Arara com limite de 2.300, fecha 4 e vence 11',
      );
      final card = house.cards.last;
      expect((card.name, card.closingDay, card.dueDay), ('Arara', 4, 11));
      expect(card.creditLimit, const Money.fromCents(230000));

      await agreed('o Arara agora vence dia 14', on: house);
      expect(house.cards.last.dueDay, 14);
      expect(house.cards.last.closingDay, 4);

      await agreed('apaga o cartão Arara', on: house);
      expect(house.cards, hasLength(1));

      final back = await house.say('devolve o cartão Arara');
      expect(back['text'], contains('Arara'));
      expect(house.cards, hasLength(2));
    });

    test('RN-351 · parcela: "em 10 de 120, já paguei 3" deixa a próxima na 4, '
        'e o valor se corrige', () async {
      final house = await demo();
      final asked = await house.say(
        'comprei uma TV no Ipê em 10 de 120, já paguei 3',
      );
      expect(asked['text'], contains('4 de 10'));
      await house.say('pode');
      expect(house.finances.debts.last.creditor, 'TV');
      expect(
        house.finances.debts.last.installmentAmount,
        const Money.fromCents(12000),
      );

      await agreed('a parcela da TV na verdade é 125', on: house);
      expect(
        house.finances.debts.last.installmentAmount,
        const Money.fromCents(12500),
      );

      await agreed('tira a parcela da TV', on: house);
      expect(house.finances.debts, hasLength(1));
    });

    test('dívida: parcelada e pelo saldo, corrigir e apagar', () async {
      final house = await agreed(
        'cadastra a dívida com a Loja do Zeca, 10 parcelas de 150, já '
        'paguei 2, vence dia 25',
      );
      final debt = house.finances.debts.last;
      expect(debt.creditor, 'Loja do Zeca');
      expect((debt.paidInstallments, debt.totalInstallments), (2, 10));
      expect(debt.installmentAmount, const Money.fromCents(15000));

      await agreed('a Loja do Zeca quita por 900', on: house);
      expect(
        house.finances.debts.last.payoffQuote!.amount,
        const Money.fromCents(90000),
      );

      await agreed('devo 480 para o mecânico', on: house);
      expect(house.finances.debts.last.creditor, 'Mecânico');
      expect(
        house.finances.debts.last.informedBalance,
        const Money.fromCents(48000),
      );

      await agreed('exclui a dívida do mecânico', on: house);
      expect(house.finances.debts, hasLength(2));
    });

    test('conta fixa: cadastrar, corrigir com dois valores na frase e '
        'encerrar', () async {
      final house = await agreed(
        'cadastra a conta fixa Internet de 90 todo dia 15',
      );
      final line = house.finances.plan.lines.last;
      expect(
        (line.name, line.amount.cents, line.dueDay),
        ('Internet', 9000, 15),
      );

      await agreed('o aluguel subiu de 1000 para 1.150', on: house);
      expect(house.finances.plan.lines.first.amount.cents, 115000);

      await agreed('encerra a internet', on: house);
      expect(house.finances.plan.lines.single.name, 'Aluguel');
    });

    test('RN-1171 · "não, vence dia 12" muda a proposta aberta, e só o sim '
        'grava', () async {
      final house = await demo();
      await house.say('cadastra o cartão Arara, fecha dia 3 e vence dia 10');
      final before = house.written;

      final fixed = await house.say('não, vence dia 12');
      expect('${fixed['proposta']}', contains('dia 12'));
      expect('${fixed['proposta']}', contains('Arara'));
      expect(house.written, before);

      await house.say('isso');
      expect(house.cards.last.dueDay, 12);
      expect(house.cards.last.closingDay, 3);
    });

    test('um gasto com a proposta aberta continua sendo um gasto', () async {
      final house = await demo();
      await house.say('cadastra o cartão Arara, fecha dia 3 e vence dia 10');

      await house.say('gastei 45 no mercado');

      expect(house.book.entries.single.amount, const Money.fromCents(4500));
      expect(house.cards, hasLength(1));
    });
  });

  group('caminho triste da demonstração', () {
    test('faltou um dado: a Juju diz como falar, e nada é proposto', () async {
      final house = await demo();
      final body = await house.say('cadastra o cartão Arara');

      expect(body.containsKey('proposta'), isFalse);
      expect(body['text'], contains('Faltou um dado'));
    });

    test('dia 32 e parcela 12 de 10 são recusados pelas regras de '
        'sempre', () async {
      final house = await demo();
      final before = house.written;
      for (final phrase in [
        'cadastra o cartão Arara, fecha dia 3 e vence dia 32',
        'comprei uma TV no Ipê em 10 vezes de 120, já paguei 12',
      ]) {
        final body = await house.say(phrase);
        expect(body.containsKey('proposta'), isFalse, reason: phrase);
        expect(body['text'], startsWith('Não deu'));
      }
      expect(house.written, before);
    });

    test('item que não existe: a Juju pergunta qual, com os nomes do '
        'cadastro', () async {
      final house = await RegistryHouse.open(const [], demo: DemoChatClient());
      await agreed(
        'cadastra o cartão Arara, fecha dia 3 e vence dia 10',
        on: house,
      );
      final before = house.written;

      final body = await house.say('apaga o cartão Tatu');

      expect(body['text'], allOf(contains('Arara'), contains('Ipê')));
      expect(house.written, before);
    });
  });
}
