import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/portuguese_stemmer.dart';
import 'package:server/src/demo/nlp/text_similarity.dart';

/// Uma palavra que aponta para uma categoria: o nome dela ou uma pista do
/// dia a dia ("drogaria" aponta para "Saúde e farmácia").
typedef CategoryWord = ({String word, String id, String name});

/// Uma categoria citada na frase e onde, no texto sem acento.
typedef CategoryMention = ({String id, String name, String word, int start});

/// Acha as categorias citadas numa frase, em três passos, do mais seguro ao
/// mais solto.
///
/// 1. Palavra exata, da mais longa para a mais curta: "vale alimentação"
///    antes de "vale", "gasolina" antes de "gás". Cada pedaço do texto só
///    serve a uma palavra.
/// 2. Mesmo radical ("feirinha" e "feira") ou erro de digitação, pela
///    distância de edição ("farmacai" e "açogue").
/// 3. Nome de loja parecido com uma pista, por trigramas: "drogasil" se
///    parece com "drogaria".
final class CategoryMatcher {
  /// Cria o buscador sobre as palavras [words].
  new(List<CategoryWord> words)
    : _words = [...words]
        ..sort((a, b) => b.word.trim().length - a.word.trim().length);

  final List<CategoryWord> _words;

  /// Palavras comuns em frase de gasto que ficam perto de alguma pista e
  /// não podem virar categoria por parecença ("muita" está a 1 de "multa").
  static const _common = {
    'muita', 'muito', 'pagar', 'paguei', 'gastei', 'compra', 'compras', //
    'conta', 'contas', 'lancei', 'lance', 'valor', 'certo', 'categoria', //
    'mudar', 'troca', 'passa', 'coloca', 'cancela', 'ontem', 'semana', //
  };
  static final _weekdayFair = RegExp(
    r'\b(segunda|terca|quarta|quinta|sexta)([- ]feira)\b',
  );
  static final _token = RegExp('[a-z]+');

  /// A categoria mais segura de [text]: a palavra exata mais longa ou, sem
  /// ela, a parecida mais próxima.
  CategoryMention? best(String text) {
    final all = mentions(text);
    if (all.isEmpty) return null;
    return all.reduce((a, b) => b.word.length > a.word.length ? b : a);
  }

  /// Todas as categorias citadas em [text], na ordem da frase.
  List<CategoryMention> mentions(String text) {
    // "sexta-feira" não é a feira: os espaços mantêm as posições.
    final plain = DemoText.plain(text)
        .replaceAllMapped(_weekdayFair, (m) => '${m[1]}${' ' * m[2]!.length}');
    final found = _exact(plain);
    final taken = [for (final m in found) (m.start, m.start + m.word.length)];
    for (final token in _token.allMatches(plain)) {
      if (taken.any((s) => token.start < s.$2 && s.$1 < token.end)) continue;
      final near = _near(token[0]!);
      if (near != null) found.add(_mention(near.$1, token.start, near.$2));
    }
    return found..sort((a, b) => a.start - b.start);
  }

  List<CategoryMention> _exact(String plain) {
    final padded = ' $plain ';
    final found = <CategoryMention>[];
    final taken = <(int, int)>[];
    for (final candidate in _words) {
      final needle = ' ${candidate.word}';
      var at = padded.indexOf(needle);
      while (at >= 0) {
        final span = (at, at + needle.length);
        if (!taken.any((s) => span.$1 < s.$2 && s.$1 < span.$2)) {
          taken.add(span);
          found.add(_mention(candidate, at, candidate.word.trim()));
        }
        at = padded.indexOf(needle, at + 1);
      }
    }
    return found;
  }

  /// A pista mais parecida com [token] e a palavra que descreve o gasto. Erro
  /// de digitação é descrito pela palavra certa ("farmacia"); loja parecida,
  /// pelo nome que a pessoa disse ("drogasil").
  (CategoryWord, String)? _near(String token) {
    if (token.length < 5 || _common.contains(token)) return null;
    final single = _words.where(
      (w) => !w.word.trim().contains(' ') && w.word.trim().length >= 5,
    );
    // Mesmo radical: "feirinha" é a feira, "farmácias" é a farmácia.
    final root = PortugueseStemmer.stem(token);
    final same = single
        .where((w) => PortugueseStemmer.stem(w.word.trim()) == root)
        .firstOrNull;
    if (same != null) return (same, same.word.trim());
    CategoryWord? typo;
    var distance = token.length >= 8 ? 3 : 2;
    for (final candidate in single) {
      final d = TextSimilarity.editDistance(token, candidate.word.trim());
      if (d < distance) (typo, distance) = (candidate, d);
    }
    if (typo != null) return (typo, typo.word.trim());
    final store = single
        .where((w) => TextSimilarity.trigramDice(token, w.word.trim()) >= 0.5)
        .firstOrNull;
    return store == null ? null : (store, token);
  }

  static CategoryMention _mention(CategoryWord word, int start, String said) =>
      (id: word.id, name: word.name, word: said, start: start);
}
