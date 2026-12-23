import 'package:api_contract/api_contract.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:test/test.dart';

import 'support/juju_house.dart';
import 'support/test_app.dart';
import 'support/tool_chat_client.dart';

const _categories = [
  ('housing', 'Moradia', 'fixed'),
  ('fixed-other', 'Outras contas', 'fixed'),
  ('debt-installment', 'Parcela de dívida', 'debt'),
];

/// A casa de sempre, com o aluguel de R$ 1.000 e o empréstimo cadastrados, e
/// a Juju respondendo [replies] na ordem.
Future<(TestApp, String, ToolChatClient)> _house(
  List<ChatReply> replies,
) async {
  final client = ToolChatClient(replies);
  final (server, token) = await jujuServer(client);
  for (final (id, name, block) in _categories) {
    await server.call(
      'POST',
      '/v1/categories',
      body: {'id': id, 'name': name, 'block': block, 'groupId': block},
      token: token,
    );
  }
  for (final fact in [houseBudgetFact(), houseDebtFact]) {
    await server.call('POST', '/v1/facts', body: fact, token: token);
  }
  return (server, token, client);
}

Future<Map<String, Object?>> _ask(
  TestApp server,
  String token,
  String message,
) async {
  final (_, body) = await server.call(
    'POST',
    '/v1/assistant/ask',
    body: {'message': message},
    token: token,
  );
  return body;
}

/// O que a ferramenta devolveu ao modelo na última conversa.
String _result(ToolChatClient client) => client.conversations.last
    .lastWhere((message) => message.toolCallId != null)
    .content
    .replaceAll('\u{a0}', ' ');

int _count(TestApp server, String type) =>
    server.store.events.where((event) => event.type == type).length;

ChatReply _informs(int cents) =>
    jujuCall('informar_saldo', {'valor_centavos': cents});

void main() {
  group('RN-1133 · "paguei" pela conversa', () {
    test('a conta sai de "falta pagar" e o dinheiro sai do saldo, uma vez '
        'só', () async {
      final (server, token, client) = await _house([
        _informs(300000),
        jujuText('Certo.'),
        jujuCall('pagar_conta', {'conta_id': 'bill:aluguel:2026-09'}),
        jujuText('Pronto.'),
        jujuCall('pagar_conta', {'conta_id': 'bill:aluguel:2026-09'}),
        jujuText('Já estava paga.'),
      ]);
      await _ask(server, token, 'tenho 3 mil no banco');
      final paid = await _ask(server, token, 'paguei o aluguel');

      expect(_result(client), contains(r'"saldo_agora":"R$ 2.000,00"'));
      expect(paid['actions'], [containsPair('kind', 'recorded')]);
      expect(_count(server, MoneyFactCodec.billLinked), 1);

      await _ask(server, token, 'paguei o aluguel');
      expect(_result(client), contains('já está paga; nada foi gravado'));
      expect(_count(server, MoneyFactCodec.billLinked), 1);
    });

    test('conta que não existe é recusada, e nada é lançado', () async {
      final (server, token, client) = await _house([
        jujuCall('pagar_conta', {'conta_id': 'bill:inventada:2026-09'}),
        jujuText('Não achei.'),
      ]);
      final before = _count(server, 'entry.created');

      final body = await _ask(server, token, 'paguei a piscina');

      expect(_result(client), contains('conta não encontrada'));
      expect(body['actions'], isEmpty);
      expect(_count(server, 'entry.created'), before);
    });
  });

  group('RN-1131 · o saldo informado', () {
    test('o que já estava lançado hoje não é descontado de novo', () async {
      final (server, token, client) = await _house([
        _informs(50000),
        jujuText('Anotado.'),
      ]);
      await _ask(server, token, 'tenho 500 na conta');
      expect(_result(client), contains(r'"saldo_agora":"R$ 500,00"'));
    });

    test('sem o valor, nada é gravado', () async {
      final (server, token, client) = await _house([
        jujuCall('informar_saldo', {}),
        jujuText('Quanto?'),
      ]);
      await _ask(server, token, 'meu saldo mudou');
      expect(_result(client), contains('falta o saldo'));
      expect(_count(server, MoneyFactCodec.balanceInformed), 0);
    });
  });

  group('RN-1153 · "posso comprar?"', () {
    test('responde com a conta feita e não lança nada', () async {
      final (server, token, client) = await _house([
        _informs(200000),
        jujuText('Certo.'),
        jujuCall('posso_comprar', {'valor_centavos': 250000}),
        jujuText('Não cabe.'),
      ]);
      await _ask(server, token, 'tenho 2 mil');
      final events = server.store.events.length;

      final body = await _ask(server, token, 'posso comprar um de 2500?');

      expect(_result(client), contains('é mais do que há no saldo'));
      expect(body['actions'], isEmpty);
      expect(_count(server, 'entry.created'), 1);
      expect(server.store.events.length, greaterThanOrEqualTo(events));
    });
  });

  group('RN-943 · calcular não dá origem a número inventado', () {
    test('valor que ninguém disse é recusado', () async {
      final (server, token, client) = await _house([
        jujuCall('calcular', {
          'conta': 'soma',
          'valores_centavos': [123456, 654321],
        }),
        jujuText('Não tenho.'),
      ]);
      await _ask(server, token, 'soma aí');
      expect(_result(client), contains('não apareceram'));
    });

    test('a soma do que a pessoa disse vale na resposta', () async {
      final (server, token, client) = await _house([
        jujuCall('calcular', {
          'conta': 'soma',
          'valores_centavos': [4000, 2550],
        }),
        jujuText(r'Dá R$ 65,50.'),
      ]);
      final body = await _ask(server, token, 'quanto dá 40 mais 25,50?');
      expect(_result(client), contains(r'R$ 65,50'));
      expect(body['text'], r'Dá R$ 65,50.');
    });
  });

  group('RN-1140 a RN-1150 · metas e combinados', () {
    test('a meta criada aparece na pergunta seguinte, com o guardado '
        'fora do saldo', () async {
      final (server, token, client) = await _house([
        _informs(100000),
        jujuText('Certo.'),
        jujuCall('definir_meta', {
          'nome': 'Viagem',
          'valor_centavos': 60000,
          'ate_mes': '2026-11',
        }),
        jujuText('Criei.'),
      ]);
      await _ask(server, token, 'tenho mil');
      await _ask(server, token, 'quero juntar 600 até novembro');
      final id = RegExp('"meta_id":"([^"]+)"')
          .firstMatch(_result(client))!
          .group(1)!;
      expect(_result(client), contains(r'"guardar_por_mes":"R$ 200,00"'));

      client.replies.addAll([
        jujuCall('guardar_na_meta', {'meta_id': id, 'valor_centavos': 10000}),
        jujuText('Guardado.'),
        jujuText('Seu saldo.'),
      ]);
      await _ask(server, token, 'guardei 100 pra viagem');
      await _ask(server, token, 'e agora?');
      final sent = client.conversations.last.map((m) => m.content).join('\n');
      expect(sent, contains('"nome":"Viagem"'));
      expect(sent, contains('"cents":90000'));
    });

    test('"até março", dito em setembro com o ano errado, é o março que '
        'vem', () async {
      final (server, token, client) = await _house([
        jujuCall('definir_meta', {
          'nome': 'Viagem',
          'valor_centavos': 70000,
          'ate_mes': '2026-03',
        }),
        jujuText('Criei.'),
      ]);
      await _ask(server, token, 'quero juntar 700 até março');
      expect(_result(client), contains(r'"guardar_por_mes":"R$ 100,00"'));
    });

    test('não dá para tirar mais do que há na meta', () async {
      final (server, token, client) = await _house([
        jujuCall('definir_meta', {'nome': 'Viagem', 'valor_centavos': 60000}),
        jujuText('Criei.'),
      ]);
      await _ask(server, token, 'quero juntar 600');
      final id = RegExp('"meta_id":"([^"]+)"')
          .firstMatch(_result(client))!
          .group(1)!;
      client.replies.addAll([
        jujuCall('guardar_na_meta', {
          'meta_id': id,
          'valor_centavos': 100,
          'tirar': true,
        }),
        jujuText('Não dá.'),
      ]);
      await _ask(server, token, 'tira 1 real');
      expect(_result(client), contains('nada foi gravado'));
      expect(_count(server, MoneyFactCodec.goalMoved), 0);
    });

    test('o mesmo combinado dito duas vezes fica um, e sem data é para '
        'daqui a uma semana', () async {
      final note = jujuCall('anotar', {
        'tipo': 'combinado',
        'texto': 'Segurar o delivery',
      });
      final (server, token, client) = await _house([
        note,
        jujuText('Combinado.'),
        note,
        jujuText('Já temos.'),
      ]);
      await _ask(server, token, 'fechado');
      expect(_result(client), contains('"conferir_em":"2026-09-27"'));
      await _ask(server, token, 'fechado');
      expect(_result(client), contains('"ja_existia":true'));
      expect(_count(server, MoneyFactCodec.coachNoted), 1);
    });
  });

  test(
    'o pedido de ferramenta escrito como texto nunca chega à pessoa',
    () async {
      final leak = jujuText('<\u{ff5c}DSML\u{ff5c} calls> calcular');
      final (server, token, _) = await _house([
        leak,
        jujuText('Está tudo em dia.'),
      ]);
      expect((await _ask(server, token, 'e aí?'))['text'], 'Está tudo em dia.');

      final (again, other, _) = await _house([leak, leak]);
      final body = await _ask(again, other, 'e aí?');
      expect(body['fallback'], isTrue);
      expect(body['text'], isNot(contains('DSML')));
    },
  );

  test(
    'RN-1152 · o relatório chega com os valores prontos para dizer',
    () async {
      final (server, token, client) = await _house([
        jujuCall('relatorio', {'mes': '2026-09'}),
        jujuText('Foi assim.'),
      ]);
      await _ask(server, token, 'como foi o mês?');
      expect(_result(client), contains(r'"gasto_no_vale":"R$ 30,00"'));
      expect(_result(client), contains(r'"gasto_em_dinheiro":"R$ 56,00"'));
    },
  );
}
