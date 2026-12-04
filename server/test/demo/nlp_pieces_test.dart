import 'package:server/src/demo/nlp/feature_extractor.dart';
import 'package:server/src/demo/nlp/naive_bayes_classifier.dart';
import 'package:server/src/demo/nlp/portuguese_stemmer.dart';
import 'package:server/src/demo/nlp/tf_idf_index.dart';
import 'package:server/src/demo/nlp/tokenizer.dart';
import 'package:test/test.dart';

void main() {
  group('radical (RSLP curto)', () {
    String stem(String word) => PortugueseStemmer.stem(word);

    test('as flexões do mesmo verbo viram o mesmo termo', () {
      final forms = ['gastei', 'gastou', 'gasto', 'gastos', 'gastar'];
      expect(forms.map(stem).toSet(), {'gast'});
      expect({stem('paguei'), stem('pagar'), stem('pago')}, {'pag'});
      expect({stem('contas'), stem('conta')}, {'cont'});
    });

    test('palavra curta e número não mudam', () {
      expect(stem('pix'), 'pix');
      expect(stem('uber'), 'uber');
      expect(stem('3200'), '3200');
    });

    test('o radical nunca fica com menos de 3 letras', () {
      for (final word in ['saiu', 'caiu', 'ando', 'aram', 'mente', 'ei']) {
        expect(
          stem(word).length,
          greaterThanOrEqualTo(word.length.clamp(0, 3)),
        );
      }
    });
  });

  group('tokenizador e termos', () {
    test('tira as palavras vazias, mas não as que decidem o pedido', () {
      final words = const Tokenizer().contentWords(
        'Era 15 e não 51, ó o de lá',
      );
      expect(words, ['era', '15', 'nao', '51']);
      expect(const Tokenizer().contentWords('quanto sobra?'), [
        'quanto',
        'sobra',
      ]);
    });

    test('número vira #num e a frase ganha as marcas que ela tem', () {
      final terms = const FeatureExtractor().of('Quanto gastei ontem, 12?');
      expect(terms, containsAll(['#num', '#valor', '#pergunta', '#data']));
      expect(const FeatureExtractor().of('gastei na padaria'), [
        'gast',
        'padari',
      ]);
    });
  });

  test('com pedaços de 3 letras, palavras da mesma família se encontram', () {
    const plain = FeatureExtractor();
    const pieces = FeatureExtractor(subwords: true);
    Set<String> shared(FeatureExtractor f) =>
        f.of('salario').toSet().intersection(f.of('salarial').toSet());
    expect(shared(plain), isEmpty);
    expect(shared(pieces), containsAll(['~sal', '~ala', '~lar']));
    // Marca e número não viram pedaços.
    expect(pieces.of('12').where((t) => t.startsWith('~')), isEmpty);
  });

  group('TF-IDF', () {
    final docs = [
      ('a', ['gast', 'padar']),
      ('a', ['gast', 'mercad']),
      ('b', ['gast', 'amortiz']),
    ];

    test('mesmo texto dá cosseno 1; nada em comum dá 0', () {
      final index = TfIdfIndex.fit(docs);
      expect(index.scores(['gast', 'padar'])['a'], closeTo(1, 1e-9));
      expect(index.scores(['futebol'])['a'], 0);
    });

    test('o termo raro pesa mais que o que está em todo documento', () {
      final index = TfIdfIndex.fit(docs);
      final scores = index.scores(['gast', 'amortiz']);
      expect(scores['b'], greaterThan(scores['a']!));
    });

    test('com centroides, cada rótulo vira um vetor só', () {
      final index = TfIdfIndex.fit(docs, centroids: true);
      final scores = index.scores(['gast', 'padar']);
      expect(scores.keys, unorderedEquals(['a', 'b']));
      // A média de "a" mistura padaria e mercado: não é mais idêntica.
      expect(scores['a'], lessThan(1));
    });
  });

  group('Naive Bayes', () {
    final docs = [
      ('gasto', ['gast', 'padar']),
      ('gasto', ['gast', 'mercad']),
      ('entrada', ['receb', 'salari']),
    ];

    test('as probabilidades somam 1 e o termo visto puxa o rótulo', () {
      final bayes = NaiveBayesClassifier.fit(docs);
      final p = bayes.posteriors(['receb']);
      expect(p.values.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-9));
      expect(p['entrada'], greaterThan(p['gasto']!));
    });

    test('termo nunca visto não muda nada: fica a proporção do treino', () {
      final p = NaiveBayesClassifier.fit(docs).posteriors(['xyz']);
      expect(p['gasto'], closeTo(2 / 3, 1e-9));
    });

    test('com Laplace, termo de um rótulo só não zera o outro', () {
      final p = NaiveBayesClassifier.fit(docs).posteriors(['padar']);
      expect(p['entrada'], greaterThan(0));
    });

    test('alpha maior aproxima os rótulos (menos confiança no treino)', () {
      final sharp = NaiveBayesClassifier.fit(docs, alpha: 0.1);
      final smooth = NaiveBayesClassifier.fit(docs, alpha: 5);
      expect(
        smooth.posteriors(['receb'])['entrada'],
        lessThan(sharp.posteriors(['receb'])['entrada']!),
      );
    });
  });
}
