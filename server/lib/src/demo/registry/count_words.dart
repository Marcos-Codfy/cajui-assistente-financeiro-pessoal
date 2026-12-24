/// Troca por algarismos os números por extenso que contam parcelas ou dizem
/// o dia: "dez vezes" vira "10 vezes", "dia cinco" vira "dia 5".
///
/// Só mexe no número colado a essas palavras. O resto da frase fica como
/// está, porque "um" quase sempre é artigo, e valor por extenso já é lido
/// pelo `AmountExtractor`.
abstract final class CountWords {
  static const _units = {
    'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3, 'quatro': 4, //
    'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9, 'dez': 10, //
    'onze': 11, 'doze': 12, 'treze': 13, 'catorze': 14, 'quatorze': 14, //
    'quinze': 15, 'dezesseis': 16, 'dezessete': 17, 'dezoito': 18, //
    'dezenove': 19, //
  };
  static const _tens = {
    'vinte': 20, 'trinta': 30, 'quarenta': 40, 'cinquenta': 50, //
    'sessenta': 60, 'setenta': 70, 'oitenta': 80, 'noventa': 90, //
  };

  static final String _word =
      '(?:(?:${_tens.keys.join('|')})(?: e (?:${_units.keys.join('|')}))?|'
      '${_units.keys.join('|')})';
  static final _before = RegExp(
    '\\b($_word)(?= (?:vezes|parcelas?|prestacoes|pagas)\\b)',
  );
  static final _after = RegExp(
    '\\b(dia|paguei|parcela|na|fecha|vence) ($_word)\\b(?! (?:e|mil|reais))',
  );

  /// [plain], já sem acento, com esses números em algarismos.
  static String toDigits(String plain) => plain
      .replaceAllMapped(_before, (match) => '${_value(match[1]!)}')
      .replaceAllMapped(_after, (match) => '${match[1]} ${_value(match[2]!)}');

  static int _value(String words) => words
      .split(' e ')
      .fold(0, (sum, word) => sum + (_units[word] ?? _tens[word] ?? 0));
}
