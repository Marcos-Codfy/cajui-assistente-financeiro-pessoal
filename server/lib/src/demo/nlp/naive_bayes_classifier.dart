import 'dart:math' as math;

/// Naive Bayes multinomial: a probabilidade de cada rótulo dada a contagem
/// dos termos da frase.
///
/// "Naive" (ingênuo) porque supõe que cada termo aparece independente dos
/// outros; é falso, mas funciona bem para texto curto e aprende com poucas
/// frases. A suavização de Laplace (`alpha`) soma uma contagem fictícia a
/// cada termo de cada rótulo: sem ela, um termo nunca visto num rótulo zera
/// a probabilidade dele inteira. Quanto maior `alpha`, mais o classificador
/// desconfia das contagens do treino (menos decora, mais generaliza, até o
/// ponto em que tudo fica parecido).
final class NaiveBayesClassifier<T> {
  new _(this._alpha, this._priors, this._counts, this._totals, this._vocab);

  /// Aprende com [documents], cada um com rótulo e termos.
  factory fit(List<(T, List<String>)> documents, {double alpha = 1}) {
    final docs = <T, int>{};
    final counts = <T, Map<String, int>>{};
    final totals = <T, int>{};
    final vocab = <String>{};
    for (final (label, terms) in documents) {
      docs.update(label, (n) => n + 1, ifAbsent: () => 1);
      final count = counts.putIfAbsent(label, () => {});
      for (final term in terms) {
        count.update(term, (n) => n + 1, ifAbsent: () => 1);
      }
      totals.update(
        label,
        (n) => n + terms.length,
        ifAbsent: () => terms.length,
      );
      vocab.addAll(terms);
    }
    final priors = docs.map(
      (label, n) => MapEntry(label, math.log(n / documents.length)),
    );
    return NaiveBayesClassifier._(alpha, priors, counts, totals, vocab);
  }

  final double _alpha;
  final Map<T, double> _priors;
  final Map<T, Map<String, int>> _counts;
  final Map<T, int> _totals;
  final Set<String> _vocab;

  /// A probabilidade de cada rótulo para [terms]; somam 1. Termo que o
  /// treino nunca viu é ignorado, em vez de puxar para um rótulo qualquer.
  Map<T, double> posteriors(List<String> terms) {
    final known = terms.where(_vocab.contains).toList();
    final logs = {
      for (final label in _priors.keys) label: _logLikelihood(label, known),
    };
    final top = logs.values.reduce(math.max);
    final exp = logs.map((label, v) => MapEntry(label, math.exp(v - top)));
    final sum = exp.values.fold<double>(0, (a, b) => a + b);
    return exp.map((label, v) => MapEntry(label, v / sum));
  }

  double _logLikelihood(T label, List<String> terms) {
    final count = _counts[label]!;
    final denominator = _totals[label]! + _alpha * _vocab.length;
    return terms.fold(
      _priors[label]!,
      (sum, term) =>
          sum + math.log(((count[term] ?? 0) + _alpha) / denominator),
    );
  }
}
