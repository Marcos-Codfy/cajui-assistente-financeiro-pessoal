/// Reduz a palavra ao radical, numa versão curta do RSLP (o removedor de
/// sufixos do português de Orengo e Huyck).
///
/// Serve para "gastei", "gastou", "gasto" e "gastos" virarem o mesmo termo
/// "gast": o classificador aprende uma vez o que a frase de treino diz de um
/// jeito e reconhece a de validação dita de outro. A palavra chega sem
/// acento, então os sufixos também estão sem acento. Os passos seguem a
/// ordem do RSLP: plural, advérbio, aumentativo e diminutivo, substantivo
/// (ou, se nada saiu, verbo) e a vogal final. O futuro do pretérito ("-aria")
/// ficou de fora: em conversa de gasto ele quase não aparece, e cortava
/// "padaria" em "pad".
abstract final class PortugueseStemmer {
  /// O menor radical aceito: tirar mais deixaria palavras diferentes iguais.
  static const _minStem = 3;

  static const _plural = [
    ('oes', 'ao'), ('aes', 'ao'), ('ais', 'al'), ('eis', 'el'), //
    ('ois', 'ol'), ('res', 'r'), ('les', 'l'), ('ns', 'm'), ('s', ''), //
  ];
  static const _adverb = [('mente', '')];
  static const _diminutive = [
    ('zinho', ''), ('zinha', ''), ('inho', ''), ('inha', ''), ('zao', ''), //
  ];
  static const _noun = [
    ('amento', ''), ('imento', ''), ('mento', ''), ('acao', ''), //
    ('idade', ''), ('ismo', ''), ('ista', ''), ('avel', ''), ('ivel', ''), //
    ('eiro', ''), ('eira', ''), ('ador', ''), ('edor', ''), ('encia', ''), //
  ];
  static const _verb = [
    ('aram', ''), ('eram', ''), ('iram', ''), ('avam', ''), ('asse', ''), //
    ('ando', ''), ('endo', ''), ('indo', ''), //
    ('ado', ''), ('ada', ''), ('ido', ''), ('ida', ''), ('ava', ''), //
    ('ou', ''), ('ei', ''), ('eu', ''), ('iu', ''), ('ar', ''), ('er', ''), //
    ('ir', ''), ('am', ''), ('em', ''), ('i', ''), //
  ];

  /// O radical de [word], que já vem em minúsculas e sem acento.
  static String stem(String word) {
    if (word.length <= _minStem || !_isWord(word)) return word;
    var root = _strip(word, _plural);
    root = _strip(root, _adverb);
    root = _strip(root, _diminutive);
    final noun = _strip(root, _noun);
    root = noun != root ? noun : _strip(root, _verb);
    return _spelling(_vowel(root));
  }

  static bool _isWord(String word) => !word.contains(RegExp('[0-9]'));

  /// Troca o primeiro sufixo de [rules] que caiba, deixando o radical mínimo.
  static String _strip(String word, List<(String, String)> rules) {
    for (final (suffix, put) in rules) {
      final keep = word.length - suffix.length;
      if (word.endsWith(suffix) && keep + put.length >= _minStem) {
        return word.substring(0, keep) + put;
      }
    }
    return word;
  }

  static String _vowel(String word) =>
      word.length > _minStem && RegExp(r'[aeo]$').hasMatch(word)
      ? word.substring(0, word.length - 1)
      : word;

  /// "paguei" perde o "ei" e fica "pagu"; "pagar" fica "pag". O "u" só
  /// existia para o som do "g" antes de "e" e "i", e sai.
  static String _spelling(String root) {
    if (root.endsWith('gu')) return root.substring(0, root.length - 1);
    if (root.endsWith('qu')) return '${root.substring(0, root.length - 2)}c';
    return root;
  }
}
