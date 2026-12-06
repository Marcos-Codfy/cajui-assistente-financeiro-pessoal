import 'package:domain/domain.dart';
import 'package:test/test.dart';

/// Números e reais por extenso, para a voz da Juju (BL-135). Os exemplos
/// são os que a Juju mais diz: sobra, gasto e parcela.
void main() {
  group('BL-135 · número por extenso', () {
    const cases = {
      0: 'zero',
      1: 'um',
      15: 'quinze',
      21: 'vinte e um',
      100: 'cem',
      101: 'cento e um',
      240: 'duzentos e quarenta',
      1000: 'mil',
      1240: 'mil duzentos e quarenta',
      1500: 'mil e quinhentos',
      1005: 'mil e cinco',
      2000: 'dois mil',
      21345: 'vinte e um mil trezentos e quarenta e cinco',
      1000000: 'um milhão',
      1200000: 'um milhão e duzentos mil',
      2500000: 'dois milhões e quinhentos mil',
      -3: 'menos três',
    };
    for (final MapEntry(key: value, value: words) in cases.entries) {
      test('$value → $words', () => expect(MoneyWords.number(value), words));
    }
  });

  group('BL-135 · reais por extenso', () {
    test('o exemplo da sobra', () {
      expect(
        MoneyWords.brl(const Money.fromCents(124050)),
        'mil duzentos e quarenta reais e cinquenta centavos',
      );
    });

    test('singular de real e de centavo', () {
      expect(MoneyWords.brl(const Money.fromCents(100)), 'um real');
      expect(
        MoneyWords.brl(const Money.fromCents(101)),
        'um real e um centavo',
      );
    });

    test('só centavos, só reais e o valor negativo', () {
      expect(MoneyWords.brl(const Money.fromCents(50)), 'cinquenta centavos');
      expect(
        MoneyWords.brl(const Money.fromCents(4500)),
        'quarenta e cinco reais',
      );
      expect(
        MoneyWords.brl(const Money.fromCents(-890)),
        'menos oito reais e noventa centavos',
      );
    });
  });

  test('auditoria · milhão redondo pede o "de"', () {
    expect(
      MoneyWords.brl(const Money.fromCents(100000000)),
      'um milhão de reais',
    );
    expect(
      MoneyWords.brl(const Money.fromCents(200000000)),
      'dois milhões de reais',
    );
    expect(
      MoneyWords.brl(const Money.fromCents(120000000)),
      'um milhão e duzentos mil reais',
    );
  });
}
