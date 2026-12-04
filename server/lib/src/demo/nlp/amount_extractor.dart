import 'package:server/src/demo/demo_text.dart';

/// Um valor achado na frase, em centavos, e onde ele está no texto sem
/// acento.
typedef AmountMention = ({int cents, int start, int end});

/// Acha os valores em dinheiro da frase, em algarismos ou por extenso.
///
/// A leitura é gulosa: em cada ponto da frase, pega o maior pedaço que forma
/// um valor ("trinta e cinco reais e cinquenta" é R$ 35,50, e não 30, 5 e
/// 50). Gíria de dinheiro ("conto", "pila", "mango") conta como "reais".
/// Número de parcela ("3x"), de dia ("dia 5") e de quantidade de tempo ("3
/// dias") não é dinheiro. Número solto por extenso só vale se não puder ser
/// artigo: "um tênis de 250" é 250, e não 1.
abstract final class AmountExtractor {
  static final _token = RegExp(
    r'\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:,\d{1,2})?|[a-z]+',
  );
  static final _isoDate = RegExp(r'\b\d{4}-\d{2}-\d{2}\b');

  static const _small = {
    'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3, 'quatro': 4, //
    'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9, //
  };
  static const _large = {
    'dez': 10, 'onze': 11, 'doze': 12, 'treze': 13, 'catorze': 14, //
    'quatorze': 14, 'quinze': 15, 'dezesseis': 16, 'dezessete': 17, //
    'dezoito': 18, 'dezenove': 19, 'vinte': 20, 'trinta': 30, //
    'quarenta': 40, 'cinquenta': 50, 'sessenta': 60, 'setenta': 70, //
    'oitenta': 80, 'noventa': 90, 'cem': 100, 'cento': 100, //
    'duzentos': 200, 'trezentos': 300, 'quatrocentos': 400, //
    'quinhentos': 500, 'seiscentos': 600, 'setecentos': 700, //
    'oitocentos': 800, 'novecentos': 900, //
  };
  static const _currency = {
    'real', 'reais', 'conto', 'contos', 'pila', 'pilas', 'mango', //
    'mangos', 'pau', 'paus', 'pratas', 'merreca', //
  };
  static const _notMoney = {
    'x', 'vez', 'vezes', 'parcela', 'parcelas', 'dia', 'dias', 'hora', //
    'horas', 'ano', 'anos', 'mes', 'meses', 'semana', 'semanas', //
  };

  /// Todos os valores de [text], na ordem em que aparecem.
  static List<AmountMention> all(String text) {
    final plain = DemoText.plain(text).replaceAll(_isoDate, ' ');
    final tokens = _token.allMatches(plain).toList();
    final found = <AmountMention>[];
    var at = 0;
    while (at < tokens.length) {
      final read = _readAt(tokens, at);
      if (read == null) {
        at++;
        continue;
      }
      final end = tokens[read.next - 1].end;
      found.add((cents: read.cents, start: tokens[at].start, end: end));
      at = read.next;
    }
    return found;
  }

  /// O primeiro valor de [text], em centavos.
  static int? first(String text) => all(text).firstOrNull?.cents;

  static ({int cents, int next})? _readAt(List<RegExpMatch> tokens, int at) {
    if (at > 0 && tokens[at - 1][0] == 'dia') return null;
    final whole = _digits(tokens, at) ?? _spoken(tokens, at);
    if (whole == null) return null;
    var next = whole.next;
    final after = next < tokens.length ? tokens[next][0]! : '';
    if (_notMoney.contains(after)) return null;
    if (after == 'centavos' && whole.cents % 100 == 0) {
      return (cents: whole.cents ~/ 100, next: next + 1);
    }
    final currency = _currency.contains(after);
    if (!whole.sure && !currency) return null;
    if (!currency) return (cents: whole.cents, next: next);
    next++;
    final fraction = _fraction(tokens, next);
    return fraction == null
        ? (cents: whole.cents, next: next)
        : (cents: whole.cents + fraction.cents, next: fraction.next);
  }

  /// "12", "12,50", "1.200,00", "3 mil".
  static ({int cents, int next, bool sure})? _digits(
    List<RegExpMatch> tokens,
    int at,
  ) {
    final text = tokens[at][0]!;
    if (!RegExp(r'^\d').hasMatch(text)) return null;
    final [reais, cents] = '$text,0'.split(',').take(2).toList();
    var value = int.parse(reais.replaceAll('.', '')) * 100;
    value += int.parse(cents.padRight(2, '0'));
    final thousand =
        !text.contains(',') &&
        at + 1 < tokens.length &&
        tokens[at + 1][0] == 'mil';
    return thousand
        ? (cents: value * 1000, next: at + 2, sure: true)
        : (cents: value, next: at + 1, sure: true);
  }

  /// "trinta e cinco", "dois mil e quinhentos", "cento e vinte".
  static ({int cents, int next, bool sure})? _spoken(
    List<RegExpMatch> tokens,
    int at,
  ) {
    var (total, current, words, next) = (0, 0, 0, at);
    while (next < tokens.length) {
      final word = tokens[next][0]!;
      final value = _small[word] ?? _large[word];
      if (value == null && word != 'mil') break;
      if (value != null) current += value;
      if (word == 'mil') {
        total += (current == 0 ? 1 : current) * 1000;
        current = 0;
      }
      words++;
      next++;
      if (_joins(tokens, next)) next++;
    }
    if (words == 0) return null;
    final reais = total + current;
    final sure = words > 1 || reais >= 10;
    return (cents: reais * 100, next: next, sure: sure);
  }

  /// O "e" entre dois números: "trinta e cinco".
  static bool _joins(List<RegExpMatch> tokens, int at) {
    if (at + 1 >= tokens.length || tokens[at][0] != 'e') return false;
    final word = tokens[at + 1][0]!;
    return _small.containsKey(word) ||
        _large.containsKey(word) ||
        word == 'mil';
  }

  /// Os centavos depois de "reais": "e cinquenta", "e 30 centavos".
  static ({int cents, int next})? _fraction(List<RegExpMatch> tokens, int at) {
    if (at >= tokens.length || tokens[at][0] != 'e') return null;
    if (at + 1 >= tokens.length) return null;
    final part = _digits(tokens, at + 1) ?? _spoken(tokens, at + 1);
    if (part == null || part.cents >= 10000 || part.cents % 100 != 0) {
      return null;
    }
    final next = part.next < tokens.length && tokens[part.next][0] == 'centavos'
        ? part.next + 1
        : part.next;
    return (cents: part.cents ~/ 100, next: next);
  }
}
