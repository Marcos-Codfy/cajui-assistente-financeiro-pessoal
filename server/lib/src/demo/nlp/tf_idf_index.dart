import 'dart:math' as math;

/// Um índice TF-IDF: cada documento vira um vetor de pesos dos seus termos, e
/// a pergunta é comparada com eles pela similaridade de cosseno.
///
/// TF (frequência do termo) diz o quanto o termo pesa no documento; IDF
/// (frequência inversa nos documentos) baixa o peso do termo que aparece
/// em quase toda frase, como "gast", e sobe o do raro, como "amortiz". O
/// cosseno mede
/// o ângulo entre os vetores: 1 é o mesmo assunto, 0 é nada em comum, e o
/// tamanho da frase não importa.
///
/// Com `centroids`, cada rótulo vira um vetor só, a média dos seus documentos
/// (o método de Rocchio). É mais grosso que comparar com cada frase, e por
/// isso decora menos: uma frase de treino estranha não puxa sozinha a
/// resposta.
final class TfIdfIndex<T> {
  new _(this._idf, this._vectors);

  /// Monta o índice com [documents], cada um com rótulo e termos.
  factory fit(List<(T, List<String>)> documents, {bool centroids = false}) {
    final idf = _inverseFrequencies(documents.map((doc) => doc.$2));
    final vectors = [
      for (final (label, terms) in documents) (label, _vector(terms, idf)),
    ];
    return TfIdfIndex._(idf, centroids ? _averaged(vectors) : vectors);
  }

  final Map<String, double> _idf;
  final List<(T, Map<String, double>)> _vectors;

  /// A maior similaridade de cada rótulo com [terms], entre 0 e 1.
  Map<T, double> scores(List<String> terms) {
    final query = _vector(terms, _idf);
    final best = <T, double>{};
    for (final (label, vector) in _vectors) {
      final similarity = _dot(query, vector);
      if (similarity > (best[label] ?? -1)) best[label] = similarity;
    }
    return best;
  }

  static Map<String, double> _inverseFrequencies(
    Iterable<List<String>> documents,
  ) {
    final count = <String, int>{};
    for (final terms in documents) {
      for (final term in terms.toSet()) {
        count.update(term, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final total = documents.length;
    return {
      for (final MapEntry(key: term, value: n) in count.entries)
        term: math.log((1 + total) / (1 + n)) + 1,
    };
  }

  /// O vetor normalizado de [terms]. TF sublinear (1 + log da contagem): a
  /// palavra repetida pesa mais, mas não o dobro. Termo fora do vocabulário
  /// não pesa nada.
  static Map<String, double> _vector(
    List<String> terms,
    Map<String, double> idf,
  ) {
    final count = <String, int>{};
    for (final term in terms) {
      if (idf.containsKey(term)) {
        count.update(term, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final weights = {
      for (final MapEntry(key: term, value: n) in count.entries)
        term: (1 + math.log(n)) * idf[term]!,
    };
    return _normalized(weights);
  }

  static Map<String, double> _normalized(Map<String, double> weights) {
    final norm = math.sqrt(
      weights.values.fold<double>(0, (sum, w) => sum + w * w),
    );
    if (norm == 0) return const {};
    return weights.map((term, w) => MapEntry(term, w / norm));
  }

  static List<(L, Map<String, double>)> _averaged<L>(
    List<(L, Map<String, double>)> vectors,
  ) {
    final sums = <L, Map<String, double>>{};
    for (final (label, vector) in vectors) {
      final sum = sums.putIfAbsent(label, () => {});
      vector.forEach((term, w) => sum[term] = (sum[term] ?? 0) + w);
    }
    return [
      for (final MapEntry(key: label, value: sum) in sums.entries)
        (label, _normalized(sum)),
    ];
  }

  static double _dot(Map<String, double> a, Map<String, double> b) {
    var sum = 0.0;
    a.forEach((term, w) => sum += w * (b[term] ?? 0));
    return sum;
  }
}
