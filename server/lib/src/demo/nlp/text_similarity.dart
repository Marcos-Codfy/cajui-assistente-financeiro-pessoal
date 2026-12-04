import 'dart:math' as math;

/// Duas medidas de parecença entre palavras, para aceitar erro de digitação
/// e variação de nome de loja.
abstract final class TextSimilarity {
  /// A distância de edição entre [a] e [b]: quantas letras é preciso pôr,
  /// tirar, trocar ou inverter de lugar para uma virar a outra (Levenshtein
  /// com a troca de vizinhas, a variante "OSA" de Damerau). "farmacai" está a
  /// 1 de "farmacia": no teclado do celular, letra trocada de lugar é o erro
  /// mais comum, e no Levenshtein puro ela custaria 2.
  static int editDistance(String a, String b) {
    var before = List<int>.filled(b.length + 1, 0);
    var previous = List<int>.generate(b.length + 1, (j) => j);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0)..[0] = i;
      for (var j = 1; j <= b.length; j++) {
        current[j] = _cell(a, b, i, j, before, previous, current);
      }
      before = previous;
      previous = current;
    }
    return previous[b.length];
  }

  static int _cell(
    String a,
    String b,
    int i,
    int j,
    List<int> before,
    List<int> previous,
    List<int> current,
  ) {
    final cost = a[i - 1] == b[j - 1] ? 0 : 1;
    var best = math.min(
      math.min(previous[j] + 1, current[j - 1] + 1),
      previous[j - 1] + cost,
    );
    final swapped =
        i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1];
    if (swapped) best = math.min(best, before[j - 2] + 1);
    return best;
  }

  /// O quanto [a] e [b] dividem pedaços de 3 letras (trigramas), de 0 a 1,
  /// pelo coeficiente de Dice. "drogasil" e "drogaria" dividem "dro", "rog"
  /// e "oga": 0,5. Serve para nome de loja que não está em lista nenhuma.
  static double trigramDice(String a, String b) {
    final x = _trigrams(a);
    final y = _trigrams(b);
    if (x.isEmpty || y.isEmpty) return 0;
    final shared = x.where(y.contains).length;
    return 2 * shared / (x.length + y.length);
  }

  static Set<String> _trigrams(String word) => {
    for (var i = 0; i + 3 <= word.length; i++) word.substring(i, i + 3),
  };
}
