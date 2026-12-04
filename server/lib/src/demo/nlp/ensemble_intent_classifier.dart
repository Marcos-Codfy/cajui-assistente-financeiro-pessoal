import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_intent.dart';
import 'package:server/src/demo/nlp/feature_extractor.dart';
import 'package:server/src/demo/nlp/intent_classifier.dart';
import 'package:server/src/demo/nlp/intent_examples.dart';
import 'package:server/src/demo/nlp/naive_bayes_classifier.dart';
import 'package:server/src/demo/nlp/rule_intent_classifier.dart';
import 'package:server/src/demo/nlp/tf_idf_index.dart';

/// Os pesos e limites do conjunto, ajustados olhando só a validação.
typedef EnsembleSettings = ({
  double tfIdfWeight,
  double bayesWeight,
  double ruleWeight,
  double alpha,
  bool centroids,
  bool subwords,
  double threshold,
});

/// Lê o pedido somando três votos: a similaridade TF-IDF com as frases de
/// treino, a probabilidade do Naive Bayes e as regras antigas.
///
/// Cada um erra de um jeito: o TF-IDF se apega a palavras raras, o Naive
/// Bayes à frequência delas, e as regras só conhecem o que alguém escreveu.
/// Somados com peso, um cobre o outro. Quando nem a soma passa do limite de
/// confiança, a resposta é `unknown`: a Juju pergunta em vez de chutar e
/// gravar errado.
final class EnsembleIntentClassifier implements IntentClassifier {
  new _(this._settings, this._features, this._index, this._bayes);

  /// Aprende com [examples] (as frases de treino, por padrão).
  factory trained({
    EnsembleSettings settings = defaults,
    Map<DemoIntent, List<String>> examples = IntentExamples.byIntent,
  }) {
    final features = FeatureExtractor(subwords: settings.subwords);
    final documents = [
      for (final MapEntry(key: intent, value: texts) in examples.entries)
        for (final text in texts) (intent, features.of(text)),
    ];
    return EnsembleIntentClassifier._(
      settings,
      features,
      TfIdfIndex.fit(documents, centroids: settings.centroids),
      NaiveBayesClassifier.fit(documents, alpha: settings.alpha),
    );
  }

  /// Os valores escolhidos na rodada em vigor. Rodada 2: as regras pesam
  /// metade e o limite caiu de 0,35 para 0,25. Rodada 3: o TF-IDF compara
  /// com o centroide de cada pedido, e não com cada frase, e os radicais
  /// entram também em pedaços de 3 letras; o treino caiu e a validação
  /// subiu, que é o sinal de que decorava menos. Com centroides, alfa 1
  /// alisava demais e errava frases do próprio treino, como "o que gastei
  /// este mês?" (pouco ajuste); ficou 0,3. O histórico está em
  /// `docs/demo-juju-nlp.md`.
  static const EnsembleSettings defaults = (
    tfIdfWeight: 1,
    bayesWeight: 1,
    ruleWeight: 0.5,
    alpha: 0.3,
    centroids: true,
    subwords: true,
    threshold: 0.25,
  );

  final EnsembleSettings _settings;
  final FeatureExtractor _features;
  final TfIdfIndex<DemoIntent> _index;
  final NaiveBayesClassifier<DemoIntent> _bayes;
  static const _rules = RuleIntentClassifier();

  @override
  IntentGuess classify(String text, DemoCatalog catalog) {
    final scores = this.scores(text, catalog);
    final best = scores.entries.reduce((a, b) => b.value > a.value ? b : a);
    return best.value < _settings.threshold
        ? (intent: DemoIntent.unknown, confidence: best.value)
        : (intent: best.key, confidence: best.value);
  }

  /// A nota de cada pedido, entre 0 e 1: a média ponderada dos três votos.
  Map<DemoIntent, double> scores(String text, DemoCatalog catalog) {
    final terms = _features.of(text);
    final similar = _index.scores(terms);
    final likely = _bayes.posteriors(terms);
    final ruled = _rules.classify(text, catalog).intent;
    final s = _settings;
    final total = s.tfIdfWeight + s.bayesWeight + s.ruleWeight;
    return {
      for (final intent in DemoIntent.values)
        intent:
            (s.tfIdfWeight * (similar[intent] ?? 0) +
                s.bayesWeight * (likely[intent] ?? 0) +
                (ruled == intent ? s.ruleWeight : 0)) /
            total,
    };
  }
}
