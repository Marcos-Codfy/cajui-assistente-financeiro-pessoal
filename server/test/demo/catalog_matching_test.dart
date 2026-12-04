import 'package:server/src/demo/nlp/entry_matcher.dart';
import 'package:test/test.dart';

import 'corpus/eval_house.dart';

void main() {
  final catalog = EvalHouse.catalog;
  String? category(String text) => catalog.categoryIn(text)?.id;

  group('categoria', () {
    test('a palavra mais longa vence: "gasolina" não é o "gás"', () {
      expect(category('25 de gasolina'), 'transport');
      expect(category('paguei a conta de luz'), 'utilities');
      expect(catalog.categoryIn('paguei a conta de luz')?.word, 'conta de luz');
    });

    test('erro de digitação, radical e nome de loja', () {
      expect(category('gastei 89,90 na farmacai'), 'health');
      expect(category('larguei 200 no açogue'), 'butcher');
      expect(category('45 na feirinha'), 'street-market');
      expect(category('comprei na drogasil'), 'health');
    });

    test('"sexta-feira" não é a feira, e palavra comum não vira categoria', () {
      expect(category('foi na sexta-feira'), isNull);
      expect(category('gastei muita coisa'), isNull);
      expect(category('paguei o gás'), 'utilities');
      expect(category('qualquer coisa'), isNull);
    });

    test('a palavra própria do nome também aponta: "saúde"', () {
      expect(category('troca pra saúde'), 'health');
    });
  });

  group('forma de pagamento', () {
    test('vale a primeira dita; o cartão pelo nome ganha do genérico', () {
      expect(catalog.paymentIn('no pix, não no cartão'), 'pix');
      expect(catalog.paymentIn('no cartão jabuti'), 'card-jabuti');
      expect(catalog.paymentIn('no crédito'), 'card-ipe');
    });

    test('erro de uma letra ainda conta; sem forma, nada', () {
      expect(catalog.paymentIn('foi no debto'), 'debito');
      expect(catalog.paymentIn('gastei 10'), isNull);
    });
  });

  group('qual lançamento antigo a frase cita', () {
    final matcher = EntryMatcher(catalog, EvalHouse.today);
    String? pick(String text) => matcher.pick(text, EvalHouse.entries);

    test('pela categoria, pela descrição, pelo valor e pela data', () {
      expect(pick('cancela o mercado'), 'e-2');
      expect(pick('apaga o uber'), 'e-3');
      expect(pick('o de 54,90'), 'e-5');
      expect(pick('o bar da sexta passada'), 'e-6');
    });

    test('valor e data juntos desempatam mais que só a categoria', () {
      // e-2 e e-3 são de ontem; só o Uber tem 18,40.
      expect(pick('o de ontem de 18,40'), 'e-3');
    });

    test('sem pista, ou com pista que nada bate, não escolhe ninguém', () {
      expect(matcher.hasCue('cancela o último'), isFalse);
      expect(pick('cancela o último'), isNull);
      expect(pick('cancela o açougue'), isNull);
    });
  });
}
