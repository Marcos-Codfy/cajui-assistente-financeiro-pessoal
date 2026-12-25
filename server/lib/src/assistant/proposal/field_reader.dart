import 'package:domain/domain.dart';
import 'package:server/src/assistant/amount_check.dart';
import 'package:server/src/assistant/proposal/proposal_field.dart';
import 'package:server/src/assistant/proposal/proposal_field_kind.dart';

/// Lê a resposta curta ao dado que faltava, sem IA: "dia 10", "vence dez".
///
/// Na conversa por voz, cada ida à IA é um segundo de silêncio. A regra é
/// estreita: só a frase que é **inteira** a resposta. "Dia 10, e o limite é
/// 2 mil" tem dois dados e segue para a IA.
abstract final class FieldReader {
  static const _units = [
    'um', 'dois', 'tres', 'quatro', 'cinco', 'seis', 'sete', 'oito', //
    'nove', 'dez', 'onze', 'doze', 'treze', 'quatorze', 'quinze', //
    'dezesseis', 'dezessete', 'dezoito', 'dezenove', 'vinte',
  ];

  static const _filler = {
    'dia', 'no', 'todo', 'e', 'o', 'a', 'em', 'fecha', 'vence', 'juju', //
    'acho', 'que', 'vencimento', 'fechamento', 'parcelas', //
    'vezes', 'sao', 'paguei', 'ja', 'foram',
  };

  static final _amount = RegExp(
    r'^(?:e |é |são |sao |deu |uns |foi )?(?:r\$ ?)?'
    r'\d[\d.]*(?:,\d{1,2})?(?: ?mil)?(?: reais)?[.!]?$',
    caseSensitive: false,
  );

  /// O valor que [text] dá a [field]; `null` quando não é só isso.
  static Object? read(String text, ProposalField field) {
    final value = switch (field.kind) {
      ProposalFieldKind.day || ProposalFieldKind.count => _number(text),
      ProposalFieldKind.money => _money(text.trim()),
      ProposalFieldKind.choice => _choice(text, field),
      // Nome qualquer frase parece: quem separa é a IA.
      ProposalFieldKind.text => null,
    };
    return value != null && field.accepts(value) ? value : null;
  }

  static int? _money(String text) {
    if (!_amount.hasMatch(text)) return null;
    final typed = AmountCheck.typedIn(text);
    return typed.length == 1 ? typed.single : null;
  }

  static String? _choice(String text, ProposalField field) {
    final said = PossibleDuplicate.normalize(text);
    final same = [
      for (final option in field.options)
        if (PossibleDuplicate.normalize(option.label) == said) option.value,
    ];
    return same.length == 1 ? same.single : null;
  }

  static int? _number(String text) {
    if (text.contains('?')) return null;
    final words = [
      for (final word in text.toLowerCase().split(
        RegExp(r'[^\p{L}\d]+', unicode: true),
      ))
        if (word.isNotEmpty) _plain(word),
    ];
    final digits = words.map(int.tryParse).nonNulls.toList();
    final spelled = words.map(_spelled).nonNulls.toList();
    final known = words.every(
      (word) =>
          _filler.contains(word) ||
          int.tryParse(word) != null ||
          _spelled(word) != null,
    );
    if (!known) return null;
    if (digits.isNotEmpty) {
      return digits.length == 1 && spelled.isEmpty ? digits.single : null;
    }
    return _joined(spelled);
  }

  /// "Vinte e cinco" são duas palavras e um número só.
  static int? _joined(List<int> parts) => switch (parts) {
    [final only] => only,
    [final tens, final unit] when tens >= 20 && unit < 10 => tens + unit,
    _ => null,
  };

  static int? _spelled(String word) {
    if (word == 'primeiro') return 1;
    if (word == 'trinta') return 30;
    if (word == 'catorze') return 14;
    final index = _units.indexOf(word);
    return index < 0 ? null : index + 1;
  }

  static const _accents = {
    'á': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', //
  };

  static String _plain(String word) =>
      word.split('').map((char) => _accents[char] ?? char).join();
}
