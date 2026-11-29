import 'package:domain/domain.dart';

/// O que a Juju de demonstração tira de uma frase: valor, parcelas, data e
/// forma de pagamento.
///
/// Sem modelo de linguagem, a leitura é por padrões. Eles cobrem o jeito
/// como as pessoas costumam falar de dinheiro ("gastei 12,50 na padaria
/// ontem", "3x no cartão"), não frase livre.
abstract final class DemoText {
  /// A frase em minúsculas e sem acento: "Açougue" e "acougue" batem igual.
  static String plain(String text) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    final lower = text.toLowerCase();
    final out = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      final at = from.indexOf(char);
      out.write(at < 0 ? char : to[at]);
    }
    return out.toString();
  }

  static final _installments = RegExp(
    r'(?:em\s+)?(\d{1,2})\s*(?:x\b|vezes|parcelas)',
  );
  static final _day = RegExp(r'\bdia\s+(\d{1,2})\b');
  static final _isoDate = RegExp(r'\b\d{4}-\d{2}-\d{2}\b');
  static final _money = RegExp(r'(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?');

  /// O valor em centavos: o primeiro número que não é dia nem parcela.
  static int? cents(String text) {
    final rest = plain(text)
        .replaceAll(_installments, ' ')
        .replaceAll(_day, ' ')
        .replaceAll(_isoDate, ' ');
    final match = _money.firstMatch(rest);
    if (match == null) return null;
    final reais = int.parse(match[1]!.replaceAll('.', ''));
    final fraction = (match[2] ?? '').padRight(2, '0');
    final value = reais * 100 + int.parse(fraction);
    return value > 0 ? value : null;
  }

  /// "3x", "em 3 vezes", "3 parcelas"; `null` quando à vista.
  static int? installments(String text) {
    final match = _installments.firstMatch(plain(text));
    final count = match == null ? null : int.parse(match[1]!);
    return count != null && count > 1 ? count : null;
  }

  /// "ontem", "anteontem" ou "dia 5", contados a partir de [today]; `null`
  /// para hoje. Dia maior que hoje é do mês passado: ninguém lança gasto
  /// no futuro.
  static LocalDate? date(String text, LocalDate today) {
    final words = plain(text);
    if (words.contains('anteontem')) return today.addDays(-2);
    if (words.contains('ontem')) return today.addDays(-1);
    final match = _day.firstMatch(words);
    if (match == null) return null;
    final day = int.parse(match[1]!);
    if (day < 1 || day > 31 || day == today.day) return null;
    if (day < today.day) return LocalDate(today.year, today.month, day);
    final back = LocalDate(today.year, today.month, 1).addDays(-1);
    return LocalDate(back.year, back.month, day > back.day ? back.day : day);
  }

  /// Se [name] e [text] têm uma palavra própria em comum: "paguei o
  /// aluguel" acha a conta "Aluguel".
  static bool shares(String text, String name) {
    final spoken = plain(text).split(RegExp('[^a-z0-9]+')).toSet();
    return plain(name)
        .split(RegExp('[^a-z0-9]+'))
        .where((word) => word.length > 2)
        .any(spoken.contains);
  }

  /// Se a frase fala de um dia: "ontem", "anteontem", "dia 5".
  static bool mentionsDate(String text) =>
      RegExp(r'ontem|\bdia\s+\d').hasMatch(plain(text));

  /// O dia de hoje que o servidor pôs no resumo do mês ("2026-11-29").
  static LocalDate parseDate(String iso) {
    final parts = iso.split('-').map(int.parse).toList();
    return LocalDate(parts[0], parts[1], parts[2]);
  }

  /// Centavos como a tela mostra: "R$ 12,50".
  static String money(Object? cents) =>
      MoneyFormat.brl(Money.fromCents(cents is int ? cents : 0));

  /// "2026-11-05" como se fala: "05/11".
  static String shortDate(Object? iso) {
    final parts = '$iso'.split('-');
    return parts.length == 3 ? '${parts[2]}/${parts[1]}' : '$iso';
  }

  /// A palavra [word] (já sem acento) como a pessoa a escreveu, com
  /// maiúscula: "acougue" em "no Açougue" vira "Açougue". Tirar o acento
  /// não muda o tamanho do texto, então a posição é a mesma nos dois.
  static String spoken(String text, String word) {
    final at = plain(text).indexOf(word);
    final original = at < 0 ? word : text.substring(at, at + word.length);
    return original[0].toUpperCase() + original.substring(1);
  }

  /// A data como as ferramentas pedem: AAAA-MM-DD.
  static String iso(LocalDate date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
