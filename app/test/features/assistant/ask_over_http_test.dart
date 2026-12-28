import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/infrastructure/http_assistant_gateway.dart';
import 'package:cajui/src/features/auth/application/device_key_store.dart';
import 'package:cajui/src/features/auth/infrastructure/cajui_api.dart';
import 'package:cajui/src/features/demo/infrastructure/in_process_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart' as shelf;

import '../../support/fake_household_key.dart';

/// O pedido como sai para a rede: o identificador que evita lançar duas
/// vezes, o servidor de antes que não o conhece, e o cancelamento de verdade.
void main() {
  late List<(String path, Map<String, Object?> body)> calls;

  /// O que responde a cada pedido.
  late FutureOr<void> Function(HttpRequest request, Map<String, Object?> body)
  answer;
  late HttpServer server;
  late HttpAssistantGateway gateway;

  setUp(() async {
    calls = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final body = jsonDecode(
          await utf8.decodeStream(request),
        ) as Map<String, Object?>;
        calls.add((request.uri.path, body));
        await answer(request, body);
      });
    gateway = HttpAssistantGateway(_api(server.port));
  });
  tearDown(() => server.close(force: true));

  Future<void> reply(
    HttpRequest request,
    Map<String, Object?> json, {
    int status = 200,
  }) async {
    request.response
      ..statusCode = status
      ..write('${jsonEncode(json)}\n');
    await request.response.close();
  }

  test('o identificador vai no pedido', () async {
    answer = (request, _) => reply(request, _certo);

    await gateway.ask('oi', requestId: 'p1', onPiece: (_) {});

    expect(calls.single.$2, containsPair('requestId', 'p1'));
  });

  test('RN-1209 · o modo vai no cabeçalho, aos pedaços ou de uma vez, e a '
      'resposta traz quem respondeu', () async {
    final sent = <String?>[];
    answer = (request, body) {
      sent.add(request.headers.value(JujuMode.header));
      final said = {'text': 'Certo.', 'actions': <Object?>[], 'modelo': 'pro'};
      // Aos pedaços, a resposta vem dentro da última linha.
      final isStreamed = body['stream'] == true;
      return reply(request, isStreamed ? {'answer': said} : said);
    };

    await gateway.ask('oi', onPiece: (_) {});
    final got = await gateway.ask('oi', mode: JujuMode.smart, onPiece: (_) {});
    await gateway.ask('oi', mode: JujuMode.flash);

    expect(sent, ['padrao', 'inteligente', 'flash']);
    expect((got as AssistantAnswered).engine, JujuEngine.pro);
  });

  test('RN-1170 · a proposta chega com as linhas, e o botão responde a '
      'ela pelo id', () async {
    answer = (request, _) => reply(request, {
      'answer': {
        'text': 'Posso guardar?',
        'actions': <Object?>[],
        'proposta': {
          'id': 'p-1',
          'titulo': 'Cartão novo',
          'linhas': [
            {'rotulo': 'Vencimento', 'valor': 'dia 10'},
          ],
          'acao': 'guardar',
        },
      },
    });

    final got = await gateway.ask('Sim', proposalId: 'p-0', onPiece: (_) {});

    expect(calls.single.$2, containsPair('proposalId', 'p-0'));
    final proposal = (got as AssistantAnswered).proposals.single;
    expect(proposal.id, 'p-1');
    expect(proposal.lines, [(label: 'Vencimento', value: 'dia 10')]);
    expect(proposal.isRemoval, isFalse);
  });

  test('servidor de antes recusa o campo que não conhece: vai de novo sem '
      'ele, uma vez só', () async {
    answer = (request, body) => body.containsKey('requestId')
        ? reply(request, _refusal, status: 400)
        : reply(request, _certo);

    final done = await gateway.ask('oi', requestId: 'p1', onPiece: (_) {});

    expect((done as AssistantAnswered).text, 'Certo.');
    expect(calls, hasLength(2));
    expect(calls.last.$2, isNot(contains('requestId')));
  });

  test('recusado também sem o campo: é o erro, sem insistir', () async {
    answer = (request, _) => reply(request, _refusal, status: 400);

    final done = await gateway.ask('oi', requestId: 'p1', onPiece: (_) {});

    expect((done as AssistantFailed).code, ErrorCode.req01);
    expect(calls, hasLength(2));
  });

  test('parar fecha a conexão, e o servidor percebe', () async {
    final hungUp = Completer<void>();
    answer = (request, _) async {
      final response = request.response
        ..bufferOutput = false
        ..write('${jsonEncode({'piece': 'Sobram dez reais.'})}\n');
      final beat = Timer.periodic(
        const Duration(milliseconds: 20),
        (_) => response.write('\n'),
      );
      await response.done.catchError((Object _) => response);
      beat.cancel();
      hungUp.complete();
    };
    final cancel = Completer<void>();
    final pieces = <String>[];
    final asking = gateway.ask(
      'oi',
      requestId: 'p1',
      onPiece: pieces.add,
      cancel: cancel.future,
    );
    while (pieces.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    cancel.complete();

    expect(await asking, isA<AssistantFailed>());
    await hungUp.future.timeout(const Duration(seconds: 5));
  });

  test('parar pergunta ao servidor o que já tinha sido gravado', () async {
    answer = (request, _) => reply(request, {
      'actions': [
        {'kind': 'recorded', 'id': 'ia-1', 'label': 'Pão', 'amountCents': 500},
      ],
    });

    final actions = await gateway.stop('p1');

    expect(calls.single.$1, '/v1/assistant/stop');
    expect(actions.single.id, 'ia-1');
  });

  test('servidor de antes não sabe parar: a lista volta vazia', () async {
    answer = (request, _) async {
      request.response.statusCode = 404;
      await request.response.close();
    };

    expect(await gateway.stop('p1'), isEmpty);
  });

  test('na demonstração, sem rede no meio, cancelar larga a leitura, e o '
      'servidor de dentro percebe', () async {
    final left = Completer<void>();
    final body = StreamController<List<int>>(onCancel: left.complete);
    final client = InProcessClient((_) => shelf.Response.ok(body.stream));
    final cancel = Completer<void>();
    final response = await client.send(
      http.AbortableRequest(
        'GET',
        Uri.parse('http://demo/'),
        abortTrigger: cancel.future,
      ),
    );
    final reading = response.stream.drain<void>();

    cancel.complete();

    await expectLater(reading, throwsA(isA<http.RequestAbortedException>()));
    await left.future.timeout(const Duration(seconds: 5));
  });
}

const Map<String, Object?> _certo = {
  'answer': {'text': 'Certo.', 'fallback': false, 'actions': <Object?>[]},
};

final Map<String, Object?> _refusal = const ApiError(
  code: ErrorCode.req01,
  ref: 'r1',
).toJson();

CajuiApi _api(int port) => CajuiApi(
  baseUrl: Uri.parse('http://127.0.0.1:$port'),
  keys: FakeHouseholdKey(),
  identity: _NoIdentity(),
);

final class _NoIdentity implements DeviceKeyStore {
  @override
  bool get exists => false;

  @override
  Future<Uint8List> publicKey() async => Uint8List(0);
}
