import 'package:domain/domain.dart';
import 'package:server/src/demo/demo_text.dart';

/// Lê a data dita na frase: "ontem", "anteontem", "há 3 dias", "sexta
/// passada", "dia 5".
///
/// Toda data é contada para trás a partir de hoje: ninguém lança gasto no
/// futuro. Por isso "sexta" é a última sexta antes de hoje, com ou sem
/// "passada", e "dia 25" depois de hoje é do mês passado. "Hoje" devolve
/// `null`, que as ferramentas já leem como hoje.
abstract final class DateReader {
  static final _daysAgo = RegExp(
    r'\bha (\d{1,2}|um|uma|dois|duas|tres) dias?\b|\b(\d{1,2}) dias? atras\b',
  );
  static final _weekday = RegExp(
    r'\b(segunda|terca|quarta|quinta|sexta|sabado|domingo)(?:[- ]feira)?\b'
    '(?! (?:parcela|vez))',
  );
  static final _day = RegExp(r'\bdia\s+(\d{1,2})\b');
  static const _weekdays = [
    'segunda', 'terca', 'quarta', 'quinta', 'sexta', 'sabado', 'domingo', //
  ];
  static const _spoken = {'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3};

  /// A data de [text], contada a partir de [today].
  static LocalDate? read(String text, LocalDate today) {
    final words = DemoText.plain(text);
    if (RegExp(r'\banteontem\b|\bantes de ontem\b').hasMatch(words)) {
      return today.addDays(-2);
    }
    if (RegExp(r'\bontem\b').hasMatch(words)) return today.addDays(-1);
    final ago = _daysAgo.firstMatch(words);
    if (ago != null) return today.addDays(-_count(ago[1] ?? ago[2]!));
    final weekday = _weekday.firstMatch(words);
    if (weekday != null) return _lastWeekday(weekday[1]!, today);
    return _dayOfMonth(words, today);
  }

  /// Se [text] diz uma data diferente de hoje.
  static bool mentions(String text) {
    final words = DemoText.plain(text);
    return RegExp(r'\b(anteontem|ontem)\b').hasMatch(words) ||
        _daysAgo.hasMatch(words) ||
        _weekday.hasMatch(words) ||
        _day.hasMatch(words);
  }

  static int _count(String said) => _spoken[said] ?? int.parse(said);

  static LocalDate _lastWeekday(String name, LocalDate today) {
    final wanted = _weekdays.indexOf(name) + 1;
    final back = (today.weekday - wanted + 7) % 7;
    return today.addDays(back == 0 ? -7 : -back);
  }

  static LocalDate? _dayOfMonth(String words, LocalDate today) {
    final match = _day.firstMatch(words);
    if (match == null) return null;
    final day = int.parse(match[1]!);
    if (day < 1 || day > 31 || day == today.day) return null;
    if (day < today.day) return LocalDate(today.year, today.month, day);
    final back = LocalDate(today.year, today.month, 1).addDays(-1);
    return LocalDate(back.year, back.month, day > back.day ? back.day : day);
  }
}
