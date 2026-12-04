import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/nlp/date_reader.dart';
import 'package:server/src/demo/nlp/edit_phrase.dart';
import 'package:server/src/demo/nlp/text_similarity.dart';
import 'package:test/test.dart';

import 'corpus/eval_house.dart';

void main() {
  group('valor por extenso e com gíria (busca gulosa)', () {
    int? cents(String text) => AmountExtractor.first(text);

    test('pega o maior pedaço que forma um valor', () {
      expect(cents('trinta e cinco reais e cinquenta'), 3550);
      expect(cents('dois mil e quinhentos de salário'), 250000);
      expect(cents('recebi cento e vinte de um bico'), 12000);
      expect(cents('comprei carne, 64 reais e 30 centavos'), 6430);
    });

    test('gíria de dinheiro conta como reais', () {
      expect(cents('gastei trinta conto na padaria'), 3000);
      expect(cents('uns 50 pila de gasolina'), 5000);
      expect(cents('caiu 3 mil do salário'), 300000);
    });

    test('parcela, dia e tempo não são dinheiro; artigo também não', () {
      expect(cents('paguei 1.200 em 10x'), 120000);
      expect(cents('foi dia 5'), isNull);
      expect(cents('há 3 dias'), isNull);
      expect(cents('comprei um tênis de 250'), 25000);
      expect(cents('comprei um tênis'), isNull);
      expect(cents('50 centavos de bala'), 50);
    });

    test('acha todos, na ordem da frase', () {
      final all = AmountExtractor.all('o de 45 era 54');
      expect(all.map((a) => a.cents), [4500, 5400]);
      expect(all.first.start, lessThan(all.last.start));
    });
  });

  group('data dita na frase', () {
    final friday = EvalHouse.today;
    String? iso(String text) => DateReader.read(text, friday)?.toString();

    test('dia da semana é sempre o último antes de hoje', () {
      expect(iso('sexta passada'), '2026-11-13');
      expect(iso('na sexta'), '2026-11-13');
      expect(iso('quarta'), '2026-11-18');
      expect(iso('segunda-feira'), '2026-11-16');
    });

    test('"ontem", "anteontem", "há N dias"; hoje não muda a data', () {
      expect(iso('ontem'), '2026-11-19');
      expect(iso('antes de ontem'), '2026-11-18');
      expect(iso('há 3 dias'), '2026-11-17');
      expect(iso('hoje'), isNull);
    });

    test('"segunda parcela" não é segunda-feira', () {
      expect(iso('paguei a segunda parcela'), isNull);
      expect(DateReader.mentions('paguei a segunda parcela'), isFalse);
    });

    test('dia depois de hoje é do mês passado', () {
      expect(
        DateReader.read('dia 31', LocalDate(2026, 11, 20)).toString(),
        '2026-10-31',
      );
    });
  });

  group('parecença entre palavras', () {
    test('letra trocada de lugar custa 1, como digitar errado no celular', () {
      expect(TextSimilarity.editDistance('farmacai', 'farmacia'), 1);
      expect(TextSimilarity.editDistance('acogue', 'acougue'), 1);
      expect(TextSimilarity.editDistance('', 'pix'), 3);
    });

    test('a distância é simétrica e zero só para palavras iguais', () {
      for (final (a, b) in [('debto', 'debito'), ('uber', 'ubre')]) {
        expect(
          TextSimilarity.editDistance(a, b),
          TextSimilarity.editDistance(b, a),
        );
        expect(TextSimilarity.editDistance(a, b), greaterThan(0));
      }
      expect(TextSimilarity.editDistance('pix', 'pix'), 0);
    });

    test('loja parecida divide trigramas; palavra curta não tem nenhum', () {
      expect(TextSimilarity.trigramDice('drogasil', 'drogaria'), 0.5);
      expect(TextSimilarity.trigramDice('ab', 'abc'), 0);
    });
  });

  group('alvo e mudança de um pedido de correção', () {
    test('"o de 45 era 54": o 45 aponta, o 54 é o novo', () {
      final split = EditPhrase.split(
        'o de 45 era 54',
        DemoIntent.correct,
        EvalHouse.catalog,
      );
      expect(AmountExtractor.first(split.target), 4500);
      expect(AmountExtractor.first(split.change), 5400);
    });

    test('a categoria nova é a última citada', () {
      final split = EditPhrase.split(
        'coloca o uber em lazer',
        DemoIntent.recategorize,
        EvalHouse.catalog,
      );
      expect(split.target, contains('uber'));
      expect(EvalHouse.catalog.categoryIn(split.change)?.id, 'leisure');
    });

    test('cancelar não tem mudança; gasto novo não tem alvo', () {
      final cat = EvalHouse.catalog;
      expect(
        EditPhrase.split('apaga o uber', DemoIntent.cancel, cat).change,
        isEmpty,
      );
      expect(
        EditPhrase.split('gastei 12', DemoIntent.expense, cat).target,
        isEmpty,
      );
    });
  });
}
