import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/infrastructure/http_assistant_gateway.dart';
import 'package:cajui/src/features/auth/application/device_key_store.dart';
import 'package:cajui/src/features/auth/infrastructure/cajui_api.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_household_key.dart';

/// BL-138 · a resposta da conversa por voz chega aos pedaços: a primeira
/// frase está no app antes de o servidor terminar, e a última linha é a
/// resposta inteira, ou o erro do catálogo.
void main() {
  late HttpServer server;
  late HttpAssistantGateway gateway;
  late List<Map<String, Object?>> bodies;

  /// O que o servidor escreve: as linhas antes da espera, e as depois.
  late List<Map<String, Object?>> before;
  late List<Map<String, Object?>> after;
  late Completer<void> gate;

  setUp(() async {
    bodies = [];
    before = [];
    after = [];
    gate = Completer<void>();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        bodies.add(
          jsonDecode(await utf8.decodeStream(request)) as Map<String, Object?>,
        );
        final response = request.response
          ..headers.contentType = ContentType.parse(
            'application/x-ndjson; charset=utf-8',
          )
          ..bufferOutput = false;
        for (final line in before) {
          response.write('${jsonEncode(line)}\n');
        }
        await response.flush();
        await gate.future;
        for (final line in after) {
          response.write('${jsonEncode(line)}\n');
        }
        await response.close();
      });
    gateway = HttpAssistantGateway(
      CajuiApi(
        baseUrl: Uri.parse('http://127.0.0.1:${server.port}'),
        keys: FakeHouseholdKey(),
        identity: _NoIdentity(),
      ),
    );
  });
  tearDown(() => server.close(force: true));

  test('a primeira frase chega antes do fim, e a resposta inteira por '
      'último', () async {
    before = [
      {'piece': 'Sobram mil reais.'},
    ];
    after = [
      {
        'answer': {
          'text': 'Sobram mil reais. A luz vence amanhã.',
          'fallback': false,
          'actions': <Object?>[],
        },
      },
    ];
    final pieces = <String>[];
    final reply = gateway.ask(
      'quanto sobra?',
      voice: true,
      onPiece: pieces.add,
    );

    await _until(() => pieces.isNotEmpty);
    expect(pieces, ['Sobram mil reais.'], reason: 'o servidor ainda espera');
    gate.complete();

    final done = await reply;
    expect((done as AssistantAnswered).text, startsWith('Sobram mil reais.'));
    expect(bodies.single, containsPair('stream', true));
    expect(bodies.single, containsPair('voice', true));
  });

  test(
    'o erro na última linha vira o erro do catálogo, com a espera',
    () async {
      after = [
        const ApiError(
          code: ErrorCode.ai02,
          ref: 'r1',
          retryAfterSeconds: 30,
        ).toJson(),
      ];
      gate.complete();

      final reply = await gateway.ask('oi', voice: true, onPiece: (_) {});

      expect(reply, isA<AssistantFailed>());
      expect((reply as AssistantFailed).code, ErrorCode.ai02);
      expect(reply.retryAfterSeconds, 30);
    },
  );

  test('o aviso de recomeço chega entre as frases, na ordem', () async {
    before = [
      {'piece': 'Vou conferir.'},
      {'reset': true},
      {'piece': 'Tudo certo.'},
    ];
    after = [
      {
        'answer': {
          'text': 'Tudo certo.',
          'fallback': false,
          'actions': <Object?>[],
        },
      },
    ];
    gate.complete();
    final seen = <String>[];

    await gateway.ask(
      'oi',
      voice: true,
      onPiece: seen.add,
      onReset: () => seen.add('<recomeço>'),
    );

    expect(seen, ['Vou conferir.', '<recomeço>', 'Tudo certo.']);
  });

  test('resposta cortada no meio, sem a última linha, é falha de rede: a '
      'frase dita fica, mas nada se inventa', () async {
    before = [
      {'piece': 'Sobram mil reais.'},
    ];
    gate.complete();
    final pieces = <String>[];

    final reply = await gateway.ask('oi', voice: true, onPiece: pieces.add);

    expect(pieces, ['Sobram mil reais.']);
    expect((reply as AssistantFailed).code, ErrorCode.net01);
  });
}

Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

final class _NoIdentity implements DeviceKeyStore {
  @override
  bool get exists => false;

  @override
  Future<Uint8List> publicKey() async => Uint8List(0);
}
