import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/text_similarity.dart';

/// Lê a forma de pagamento da frase, no vocabulário das ferramentas: o id
/// do cartão, "debito", "dinheiro", "vale", "boleto" ou "pix".
///
/// Vale a primeira forma dita: em "paguei no pix, não no cartão" é o Pix. O
/// cartão pelo nome próprio ("no Ipê") ganha do "cartão" genérico, que fica
/// com o primeiro cartão do cadastro. Erro de digitação de uma letra
/// ("debto", "dinhero") ainda conta.
abstract final class PaymentReader {
  static const _forms = {
    'debito': 'debito',
    'dinheiro': 'dinheiro',
    'especie': 'dinheiro',
    'vale': 'vale',
    'boleto': 'boleto',
    'pix': 'pix',
    'cartao': '#cartao',
    'credito': '#cartao',
  };
  static final _token = RegExp('[a-z]+');

  /// A forma dita em [text]. [namedCard] é o cartão citado pelo nome, se
  /// houver; [firstCard], o que vale para "cartão" sem nome.
  static String? read(String text, {String? namedCard, String? firstCard}) {
    for (final token in _token.allMatches(DemoText.plain(text))) {
      final form = _form(token[0]!);
      if (form == null) continue;
      if (form != '#cartao') return form;
      final card = namedCard ?? firstCard;
      if (card != null) return card;
    }
    return namedCard;
  }

  static String? _form(String word) {
    final exact = _forms[word];
    if (exact != null || word.length < 5) return exact;
    for (final MapEntry(:key, :value) in _forms.entries) {
      final limit = key.length >= 8 ? 2 : 1;
      if (key.length >= 5 && TextSimilarity.editDistance(word, key) <= limit) {
        return value;
      }
    }
    return null;
  }
}
