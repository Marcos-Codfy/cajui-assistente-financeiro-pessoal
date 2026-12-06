import 'package:domain/src/money/money.dart';

/// Números e valores por extenso, para a voz da Juju (BL-135).
///
/// O sintetizador lê "R$ 1.240,50" como "erre cifrão um ponto dois quatro
/// zero vírgula cinquenta". Escrito por extenso, ele diz o que a pessoa
/// diria: "mil duzentos e quarenta reais e cinquenta centavos".
abstract final class MoneyWords {
  static const _units = [
    'zero',
    'um',
    'dois',
    'três',
    'quatro',
    'cinco',
    'seis',
    'sete',
    'oito',
    'nove',
    'dez',
    'onze',
    'doze',
    'treze',
    'quatorze',
    'quinze',
    'dezesseis',
    'dezessete',
    'dezoito',
    'dezenove',
  ];

  static const _tens = [
    '',
    '',
    'vinte',
    'trinta',
    'quarenta',
    'cinquenta',
    'sessenta',
    'setenta',
    'oitenta',
    'noventa',
  ];

  static const _hundreds = [
    '',
    'cento',
    'duzentos',
    'trezentos',
    'quatrocentos',
    'quinhentos',
    'seiscentos',
    'setecentos',
    'oitocentos',
    'novecentos',
  ];

  /// [value] por extenso: 0 → "zero", 1240 → "mil duzentos e quarenta".
  /// Negativo ganha "menos" na frente.
  static String number(int value) {
    if (value < 0) return 'menos ${number(-value)}';
    if (value == 0) return 'zero';
    final groups = <(String, int)>[];
    var rest = value;
    for (final (size, one, many) in _scales) {
      final count = rest ~/ size;
      rest %= size;
      if (count > 0) groups.add((_scale(count, one, many), count));
    }
    if (rest > 0) groups.add((_below1000(rest), rest));
    return _join(groups);
  }

  /// [amount] em reais por extenso: R$ 45,90 → "quarenta e cinco reais e
  /// noventa centavos"; R$ 1,00 → "um real"; R$ 0,50 → "cinquenta
  /// centavos".
  static String brl(Money amount) {
    final cents = amount.cents.abs();
    final reais = cents ~/ 100;
    final rest = cents % 100;
    final sign = amount.cents < 0 ? 'menos ' : '';
    // "um milhão de reais": milhão e bilhão redondos pedem o "de".
    final of = reais > 0 && reais % 1000000 == 0 ? ' de' : '';
    final whole = reais == 1 ? 'um real' : '${number(reais)}$of reais';
    final part = rest == 1 ? 'um centavo' : '${number(rest)} centavos';
    if (reais == 0) return '$sign$part';
    if (rest == 0) return '$sign$whole';
    return '$sign$whole e $part';
  }

  static const List<(int, String, String)> _scales = [
    (1000000000, 'um bilhão', 'bilhões'),
    (1000000, 'um milhão', 'milhões'),
    (1000, 'mil', 'mil'),
  ];

  static String _scale(int count, String one, String many) {
    if (count == 1) return one;
    return '${_below1000(count)} $many';
  }

  /// "mil e quinhentos", "um milhão e duzentos mil", mas "mil quinhentos e
  /// vinte": o "e" entra antes do grupo que é uma centena redonda ou menor
  /// que cem.
  static String _join(List<(String, int)> groups) {
    final out = StringBuffer(groups.first.$1);
    for (final (words, count) in groups.skip(1)) {
      final joinsWithE = count < 100 || count % 100 == 0;
      out.write(joinsWithE ? ' e $words' : ' $words');
    }
    return out.toString();
  }

  static String _below1000(int value) {
    if (value == 100) return 'cem';
    final hundred = value ~/ 100;
    final rest = value % 100;
    final words = [
      if (hundred > 0) _hundreds[hundred],
      if (rest > 0) _below100(rest),
    ];
    return words.join(' e ');
  }

  static String _below100(int value) {
    if (value < 20) return _units[value];
    final ten = _tens[value ~/ 10];
    final unit = value % 10;
    return unit == 0 ? ten : '$ten e ${_units[unit]}';
  }
}
