import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A cor com o brilho do cartão no ponto mais forte, como o olho a vê.
Color _lit(Color tone) => Color.alphaBlend(
  BrandColors.light.sheen.withValues(alpha: BrandColors.sheenOverText),
  tone,
);

void main() {
  final toned = CajuiCardSkin.values.where((skin) => skin.top != null);

  group('as cores do cartão', () {
    test('a tinta de cada cor passa de 4,5:1 nas duas pontas', () {
      for (final skin in toned) {
        for (final tone in [skin.top!, skin.bottom!]) {
          expect(
            WcagContrast.ratio(skin.inkOn, tone),
            greaterThanOrEqualTo(4.5),
            reason: '${skin.label} reprova o texto do cartão',
          );
        }
      }
    });

    test('nos bancos, passa também com o brilho por baixo do texto', () {
      for (final skin in toned.where((skin) => skin.isBank)) {
        expect(
          WcagContrast.ratio(skin.inkOn, _lit(skin.top!)),
          greaterThanOrEqualTo(4.5),
          reason: '${skin.label} perde o texto quando a luz bate',
        );
      }
    });

    test('as iniciais se leem na plaquinha branca', () {
      for (final skin in CajuiCardSkin.values) {
        expect(
          WcagContrast.ratio(
            CajuiBankMark.inkOf(skin),
            const Color(0xFFFFFFFF),
          ),
          greaterThanOrEqualTo(4.5),
          reason: skin.label,
        );
      }
    });

    test('só banco tem iniciais, e amarelo usa tinta escura', () {
      expect(CajuiCardSkin.nubank.monogram, 'nu');
      expect(CajuiCardSkin.pequi.monogram, isNull);
      expect(CajuiCardSkin.pequi.isBank, isFalse);
      expect(CajuiCardSkin.bancoDoBrasil.inkOn, isNot(CajuiCardSkin.ink));
      expect(CajuiCardSkin.nubank.inkOn, CajuiCardSkin.ink);
    });

    test('a palavra guardada volta ao mesmo tom; a desconhecida, ao de '
        'sempre', () {
      for (final skin in CajuiCardSkin.values) {
        expect(CajuiCardSkin.of(skin.slug), skin);
      }
      expect(CajuiCardSkin.of(null), CajuiCardSkin.cajui);
      expect(CajuiCardSkin.of('roxo-neon'), CajuiCardSkin.cajui);
    });

    test('as palavras não se repetem e cabem em 20 caracteres', () {
      final slugs = CajuiCardSkin.values.map((skin) => skin.slug);
      expect(slugs.toSet(), hasLength(CajuiCardSkin.values.length));
      expect(slugs.every((slug) => slug.length <= 20), isTrue);
    });
  });

  group('CajuiCardSkin.guess', () {
    const known = {
      'Nubank da casa': CajuiCardSkin.nubank,
      'MERCADO  PAGO': CajuiCardSkin.mercadoPago,
      'cartão do itaú': CajuiCardSkin.itau,
      'Banco do Brasil (Ourocard)': CajuiCardSkin.bancoDoBrasil,
      'c6-bank': CajuiCardSkin.c6,
      'Will': CajuiCardSkin.willBank,
      'Inter': CajuiCardSkin.inter,
    };
    for (final MapEntry(key: name, value: skin) in known.entries) {
      test('"$name" é ${skin.label}', () {
        expect(CajuiCardSkin.guess(name), skin);
      });
    }

    test('o acento que vem solto, depois da letra, também vale', () {
      expect(CajuiCardSkin.guess('Itau\u0301'), CajuiCardSkin.itau);
    });

    for (final name in [
      'Internacional',
      'Neonatal',
      'Nextel',
      'Caixas',
      'Banco do Brasileiro',
      'Cartão Ipê',
      '',
      '   ',
      '!!!',
    ]) {
      test('"$name" não é banco nenhum', () {
        expect(CajuiCardSkin.guess(name), isNull);
      });
    }

    test('com dois bancos no nome, vale o primeiro', () {
      expect(CajuiCardSkin.guess('Neon e Nubank'), CajuiCardSkin.neon);
      expect(CajuiCardSkin.guess('Nubank e Neon'), CajuiCardSkin.nubank);
    });
  });
}
