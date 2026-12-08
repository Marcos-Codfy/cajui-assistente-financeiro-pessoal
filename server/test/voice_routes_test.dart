import 'dart:io';

import 'package:test/test.dart';

import 'support/test_app.dart';

/// BL-144 · As vozes extras da Juju: o pacote de uma voz feita da gravação
/// de uma pessoa de verdade desce só para quem entrou com a chave.
void main() {
  late Directory voices;
  late TestApp server;
  final package = List<int>.generate(4096, (i) => i % 251);

  setUp(() async {
    voices = Directory.systemTemp.createTempSync('cajui-voices-');
    addTearDown(() => voices.deleteSync(recursive: true));
    File('${voices.path}/cla.tar.bz2').writeAsBytesSync(package);
    server = await TestApp.start(voices: voices);
  });

  group('BL-144 · GET /v1/voices/<nome>', () {
    test('com a chave, desce o pacote inteiro, sem cópia em cache', () async {
      final response = await server.send(
        'GET',
        '/v1/voices/cla',
        headers: {'authorization': 'Bearer ${server.token()}'},
      );
      expect(response.statusCode, 200);
      expect(response.headers['content-length'], '${package.length}');
      expect(response.headers['cache-control'], 'no-store');
      final bytes = await response.read().expand((chunk) => chunk).toList();
      expect(bytes, package);
    });

    test('sem a chave, ninguém baixa a voz', () async {
      final (status, _) = await server.call('GET', '/v1/voices/cla');
      expect(status, 401);
    });

    test('voz que não existe é E-REQ-02', () async {
      final (status, body) = await server.call(
        'GET',
        '/v1/voices/ana',
        token: server.token(),
      );
      expect(status, 404);
      expect((body['error']! as Map)['code'], 'E-REQ-02');
    });

    test('nome com ponto ou barra não sai da pasta', () async {
      File('${voices.parent.path}/fora.tar.bz2').writeAsBytesSync([1]);
      addTearDown(
        () => File('${voices.parent.path}/fora.tar.bz2').deleteSync(),
      );
      for (final name in ['..%2Ffora', '.', 'CLA', 'cla.tar']) {
        final response = await server.send(
          'GET',
          '/v1/voices/$name',
          headers: {'authorization': 'Bearer ${server.token()}'},
        );
        expect(response.statusCode, 404, reason: name);
      }
    });

    test('servidor sem pasta de vozes responde que a voz não existe', () async {
      final bare = await TestApp.start();
      final (status, _) = await bare.call(
        'GET',
        '/v1/voices/cla',
        token: bare.token(),
      );
      expect(status, 404);
    });
  });
}
