import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/registry/count_words.dart';

/// Os campos de cadastro ditos numa frase: dias, limite, parcelas e valor.
///
/// Cada campo lido sai do texto antes do próximo. Assim, em "10 vezes de 120,
/// já paguei 3, vence dia 5", o que resta de número é o 120, e ele só pode
/// ser o valor.
final class RegistryFields {
  /// Lê [text].
  factory read(String text) {
    final rest = _Rest(CountWords.toDigits(DemoText.plain(text)));
    final limit = rest.amountAfter(RegExp(r'\blimite\b'));
    final payoff = rest.amountAfter(RegExp(r'\bquit\w*'));
    final closing = rest.number(_closing);
    final due = rest.number(_due) ?? rest.number(_anyDay);
    final ofTotal = rest.pair(_nextOfTotal);
    final paidOfTotal = rest.pair(_paidOfTotal);
    final next = rest.number(_next);
    final paid = rest.number(_paid) ?? rest.number(_paidAfter);
    final total = rest.number(_total) ?? rest.number(_bareTotal);
    return RegistryFields._(
      closingDay: closing,
      dueDay: due,
      limit: limit,
      payoff: payoff,
      next: ofTotal?.$1 ?? next,
      paid: paidOfTotal?.$1 ?? paid,
      total: ofTotal?.$2 ?? paidOfTotal?.$2 ?? total,
      amount: AmountExtractor.all(rest.text).lastOrNull?.cents,
    );
  }

  const new _({
    required this.closingDay,
    required this.dueDay,
    required this.limit,
    required this.payoff,
    required this.next,
    required this.paid,
    required this.total,
    required this.amount,
  });

  static final _closing = RegExp(
    r'\bfech\w*(?:\s+(?!venc)[a-z]+){0,5}\s+(\d+)\b',
  );
  static final _due = RegExp(r'\bvenc\w*(?:\s+(?!fech)[a-z]+){0,5}\s+(\d+)\b');
  static final _anyDay = RegExp(r'\bdia\s+(\d+)\b');
  static final _nextOfTotal = RegExp(
    r'\bparcela\s+(\d{1,3})\s*(?:de|/)\s*(\d{1,3})\b',
  );
  static final _paidOfTotal = RegExp(
    r'\b(\d{1,3})\s*(?:de|/)\s*(\d{1,3})\s+(?:ja\s+)?pagas\b',
  );
  static final _next = RegExp(
    r'\b(?:proxima|(?:estou|to|vou|esta|ta)\s+na)(?:\s+[a-z]+){0,4}?'
    r'\s+(\d{1,3})\b',
  );
  static final _paid = RegExp(
    r'\b(?:paguei|pagamos|pagou)\s+(?:as\s+|so\s+)?(\d{1,3})\b'
    r'(?!\s*(?:reais|conto|mil|,\d))',
  );
  static final _paidAfter = RegExp(
    r'\b(\d{1,3})\s+(?:parcelas\s+)?(?:ja\s+)?(?:estao\s+)?pagas\b',
  );
  static final _total = RegExp(
    r'\b(\d{1,3})\s*(?:x\b|vezes\b|parcelas?\b|prestacoes\b)',
  );

  /// "em 10 de 120": dez parcelas de R$ 120.
  static final _bareTotal = RegExp(r'\bem\s+(\d{1,3})(?=\s+de\s+\d)');

  /// O dia em que a fatura fecha.
  final int? closingDay;

  /// O dia em que vence.
  final int? dueDay;

  /// O limite do cartão, em centavos.
  final int? limit;

  /// O valor para quitar, em centavos.
  final int? payoff;

  /// O número da próxima parcela.
  final int? next;

  /// Quantas parcelas já foram pagas.
  final int? paid;

  /// O total de parcelas.
  final int? total;

  /// O valor, em centavos. Com dois ("subiu de 1000 para 1100"), o último.
  final int? amount;
}

/// O que ainda não foi lido da frase.
final class _Rest {
  new(this.text);

  String text;

  int? number(RegExp pattern) {
    final match = _take(pattern);
    return match == null ? null : int.tryParse(match[1]!);
  }

  (int, int)? pair(RegExp pattern) {
    final match = _take(pattern);
    return match == null ? null : (int.parse(match[1]!), int.parse(match[2]!));
  }

  /// O primeiro valor depois de [word], até a próxima vírgula de frase.
  int? amountAfter(RegExp word) {
    final match = word.firstMatch(text);
    if (match == null) return null;
    final tail = text.substring(match.end).split(RegExp(r',(?!\d)')).first;
    final found = AmountExtractor.all(tail).lastOrNull;
    if (found == null) return null;
    text = text.replaceRange(match.start, match.end + found.end, ' ');
    return found.cents;
  }

  RegExpMatch? _take(RegExp pattern) {
    final match = pattern.firstMatch(text);
    if (match != null) text = text.replaceRange(match.start, match.end, ' ');
    return match;
  }
}
