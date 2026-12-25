import 'package:api_contract/api_contract.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/registry_house.dart';

void main() {
  Future<(RegistryHouse, Map<String, Object?>)> asked(
    String tool,
    Map<String, Object?> args, {
    bool voice = false,
  }) async {
    final house = await RegistryHouse.open([
      ask(tool, args),
      jujuText('Certo.'),
    ]);
    final body = await house.say('faz isso', draws: true, voice: voice);
    return (house, body);
  }

  group('RN-1200 · as ferramentas do app', () {
    test('só vão para quem sabe desenhar', () async {
      final house = await RegistryHouse.open([
        jujuText('Oi.'),
        jujuText('Oi.'),
      ]);
      await house.say('oi, tudo certo por aí?');
      await house.say('oi, tudo certo por aí?', draws: true);

      Iterable<String> offered(int turn) =>
          house.client.offered[turn].map((tool) => tool.name);
      expect(offered(0), isNot(contains('mudar_ajuste')));
      expect(
        offered(1),
        containsAll([
          'mostrar_contas', 'montar_relatorio', 'mudar_ajuste', 'abrir_tela', //
        ]),
      );
    });

    test('RN-1201 · as contas em aberto saem com uma chamada só e sem valor '
        'escrito', () async {
      final (house, body) = await asked('mostrar_contas', {});

      expect(body['pecas'], [const BillsPiece().toJson()]);
      expect(body['text'], isNot(contains(r'R$')));
      expect(house.client.conversations, hasLength(1));
    });

    test('RN-1201 · na voz ela diz o total, porque quem ouve pode não estar '
        'olhando', () async {
      final (_, body) = await asked('mostrar_contas', {}, voice: true);

      expect(body['pecas'], [const BillsPiece().toJson()]);
      expect(body['text'], startsWith(r'Falta pagar R$'));
    });

    test('RN-1206 · o ajuste muda sem gravar nada no livro', () async {
      final (house, body) = await asked('mudar_ajuste', {
        'ajuste': 'tema',
        'valor': 'escuro',
      });

      expect(body['text'], 'Pronto, o app está no tema escuro.');
      expect(body['pecas'], [
        {'tipo': 'ajuste', 'ajuste': 'tema', 'valor': 'escuro'},
      ]);
      expect(body['actions'], isEmpty);
      expect(house.client.conversations, hasLength(1));
    });

    test('ajuste fora da lista e valor errado são recusados', () async {
      for (final args in [
        {'ajuste': 'chave_de_acesso', 'valor': 'ligado'},
        {'ajuste': 'tema', 'valor': 'roxo'},
      ]) {
        final (house, body) = await asked('mudar_ajuste', args);
        expect(body.containsKey('pecas'), isFalse);
        expect(house.lastToolResult, contains('erro'));
      }
    });

    test(
      'RN-1207 · a fatura abre pelo nome do cartão, com o id certo',
      () async {
        final (_, body) = await asked('abrir_tela', {
          'tela': 'fatura',
          'id': 'Ipê',
        });

        expect(body['pecas'], [
          {'tipo': 'tela', 'tela': 'fatura', 'id': 'card-ipe'},
        ]);
        expect(body['text'], 'Abrindo a fatura de Cartão Ipê.');
      },
    );

    test('na voz, a tela não abre sozinha: fica o botão', () async {
      final (_, body) = await asked('abrir_tela', {
        'tela': 'metas',
      }, voice: true);

      expect(body['text'], 'Toque no botão para ver as metas.');
    });

    test('cartão que não existe não abre nada', () async {
      final (_, body) = await asked('abrir_tela', {
        'tela': 'fatura',
        'id': 'Banco Que Não Existe',
      });

      expect(body.containsKey('pecas'), isFalse);
    });

    test('RN-1205 · no relatório a IA escreve a leitura, e o mês futuro é '
        'recusado', () async {
      final (house, body) = await asked('montar_relatorio', {});
      expect(body['text'], 'Certo.');
      expect(body['pecas'], [
        {'tipo': 'relatorio', 'mes': '2026-09'},
      ]);
      expect(house.client.conversations, hasLength(2));

      final (_, future) = await asked('montar_relatorio', {'mes': '2027-01'});
      expect(future.containsKey('pecas'), isFalse);
    });

    test('um gasto e um ajuste na mesma frase: os dois são ditos', () async {
      final spend = ask('lancar_despesa', {
        'descricao': 'Feira',
        'valor_centavos': 3000,
        'categoria_id': 'groceries',
      });
      final dark = ask('mudar_ajuste', {'ajuste': 'tema', 'valor': 'escuro'});
      final house = await RegistryHouse.open([
        jujuBoth([...spend.toolCalls, ...dark.toolCalls]),
      ]);

      final body = await house.say(
        'gastei 30 na feira e escurece',
        draws: true,
      );

      expect(body['text'], allOf(startsWith('Lancei'), endsWith('escuro.')));
      expect(body['actions'], hasLength(1));
      expect(body['pecas'], hasLength(1));
    });
  });
}
