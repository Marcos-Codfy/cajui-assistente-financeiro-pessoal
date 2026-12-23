import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:server/src/assistant/context/assistant_catalog.dart';
import 'package:test/test.dart';

import 'support/fixed_clock.dart';
import 'support/juju_house.dart';
import 'support/registry_house.dart';

void main() {
  Map<String, Object?> catalogOf(RegistryHouse house) => jsonDecode(
    house.client.conversations.last[1].content.substring('Cadastro: '.length),
  ) as Map<String, Object?>;

  group('RN-1175 · o cadastro que acompanha a pergunta', () {
    test('leva o saldo, as faturas, as parcelas, as dívidas e as contas '
        'fixas, com os ids', () async {
      final house = await RegistryHouse.open([
        ask('cadastrar_parcela', {
          'cartao_id': 'card-ipe',
          'descricao': 'TV da sala',
          'valor_parcela_centavos': 9900,
          'total_parcelas': 12,
          'proxima_parcela': 4,
        }),
        jujuText('Tudo certo.'),
      ]);
      await house.say('comprei uma TV');
      await house.say('sim');
      await house.say('como estou?');
      final catalog = catalogOf(house);

      final money = house.finances.moneyOn(LocalDate(2026, 9, 20));
      expect(catalog['dinheiro_agora'], {
        'saldo': MoneyFormat.brl(money.balance.amount),
        'saldo_parcial': true,
        'falta_pagar': MoneyFormat.brl(money.toPay),
        'saldo_depois_de_pagar_tudo': MoneyFormat.brl(money.afterBills),
      });
      final card = (catalog['cartoes']! as List).single as Map;
      // Fecha no dia 3: a próxima é a de outubro, daqui a 13 dias.
      expect(card['proxima_fatura'], {
        'valor': MoneyFormat.brl(const Money.fromCents(9900)),
        'fecha': '2026-10-03',
        'faltam_dias': 13,
        'vence': '2026-10-10',
      });
      expect((card['parcelas'] as List).single, {
        'parcela_id': house.finances.debts.last.id,
        'compra': 'TV da sala',
        'parcela': '4 de 12',
        'valor': MoneyFormat.brl(const Money.fromCents(9900)),
      });
      final debt = (catalog['dividas']! as List).single as Map;
      // Desde abril, no dia 10: seis já venceram até 20 de setembro.
      expect(debt['pagas'], '6 de 12');
      expect(debt['termina_em'], '2027-03');
      expect(
        (catalog['contas_fixas']! as List).single,
        containsPair('id', 'aluguel'),
      );
      expect(catalog['contas_em_aberto'], isNotEmpty);
    });

    test('a fatura fechada mostra o que falta, e depois de paga traz o id do '
        'pagamento', () async {
      final house = await RegistryHouse.open([
        ask('lancar_despesa', {
          'valor_centavos': 20000,
          'categoria_id': 'leisure',
          'forma': 'card-ipe',
          'data': '2026-08-20',
        }),
        jujuText('Lancei.'),
        ask('pagar_conta', {'conta_id': 'statement:card-ipe:2026-09'}),
        jujuText('Paga.'),
        jujuText('Ok.'),
      ]);
      await house.say('gastei 200 no Ipê em agosto');
      await house.say('paguei a fatura');
      final before = (catalogOf(house)['cartoes']! as List).single as Map;
      await house.say('e o cartão?');
      final after = (catalogOf(house)['cartoes']! as List).single as Map;

      expect(before['fatura_fechada'], containsPair('vence', '2026-09-10'));
      expect(before['fatura_fechada'], contains('falta_pagar'));
      expect(after['fatura_fechada'], containsPair('paga', true));
      expect(
        after['fatura_fechada'],
        containsPair(
          'pagamento_id',
          house.finances.money.settlements.single.id,
        ),
      );
    });

    test('é o mesmo enquanto o livro não muda, e outro logo depois de '
        'gravar', () async {
      final house = await RegistryHouse.open([
        ask('corrigir_cartao', {'cartao_id': 'card-ipe', 'nome': 'Arara'}),
      ]);
      final state = house.book;
      final catalog = AssistantCatalog(state: state, clock: const FixedClock());
      final first = catalog.now;
      expect(catalog.now, same(first));

      await house.say('muda o nome do cartão');
      await house.say('sim');
      house.server.store.events.forEach(state.apply);

      expect(catalog.now, isNot(same(first)));
      expect('${catalog.now['cartoes']}', contains('Arara'));
    });

    test(
      'RN-732 · o nome da casa sai mascarado das parcelas e das contas',
      () async {
        final house = await RegistryHouse.open([
          ask('cadastrar_conta_fixa', {
            'nome': 'Escola Betina Prado',
            'valor_centavos': 1000,
            'dia_vencimento': 5,
            'categoria_id': 'housing',
          }),
          jujuText('Ok.'),
        ]);
        await house.server.call(
          'POST',
          '/v1/facts',
          body: {
            'id': 'nomes',
            'type': 'household.named',
            'payload': {
              'names': ['Betina Prado'],
              'definedAt': '2026-09-01T00:00:00.000Z',
            },
          },
          token: house.server.token(),
        );
        await house.say('cadastra a escola');
        await house.say('sim');
        await house.say('e aí?');

        expect('${catalogOf(house)['contas_fixas']}', isNot(contains('Prado')));
      },
    );
  });
}
