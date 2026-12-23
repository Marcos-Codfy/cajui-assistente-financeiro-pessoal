import 'package:server/src/http/rate_limiter.dart';
import 'package:test/test.dart';

import 'support/test_app.dart';

/// RNF-SEC-08 · quem tem a chave gasta uma cota à parte: robô não derruba o
/// app da casa, e adivinhar a chave continua custando a cota comum.
void main() {
  Future<int> get(TestApp server, {String? token, String device = 'a'}) async {
    final (status, _) = await server.call(
      'GET',
      '/v1/entries',
      token: token,
      headers: {'x-cajui-device': device},
    );
    return status;
  }

  test(
    'com a cota global gasta por outras origens, a chave certa passa',
    () async {
      final common = RateLimiter(perOrigin: 5, global: 10);
      final server = await TestApp.start(rateLimiter: common);
      for (var i = 0; i < 10; i++) {
        common.retryAfterSeconds('robo-$i');
      }

      expect(await get(server), 429);
      expect(await get(server, token: server.token()), 200);
    },
  );

  test('a cota da casa também tem teto, por aparelho', () async {
    final server = await TestApp.start(
      memberLimiter: RateLimiter(perOrigin: 2, global: 100),
    );
    final token = server.token();

    expect(await get(server, token: token), 200);
    expect(await get(server, token: token), 200);
    expect(await get(server, token: token), 429);
    expect(await get(server, token: token, device: 'b'), 200);
  });

  test('a origem que estourou tentando chaves é recusada até com a certa: a '
      'resposta não conta qual era', () async {
    final server = await TestApp.start(
      rateLimiter: RateLimiter(perOrigin: 3, global: 100),
    );
    for (var i = 0; i < 3; i++) {
      expect(await get(server, token: 'errada-$i'), 401);
    }

    expect(await get(server, token: 'errada-3'), 429);
    expect(await get(server, token: server.token()), 429);
  });

  test('a janela que vira devolve a cota', () async {
    var now = DateTime(2026, 9, 20, 12);
    final limiter = RateLimiter(perOrigin: 1, global: 5, now: () => now)
      ..retryAfterSeconds('a');
    expect(limiter.isExhausted('a'), isTrue);

    now = now.add(const Duration(minutes: 1));

    expect(limiter.isExhausted('a'), isFalse);
  });
}
