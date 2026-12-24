/// Reconhece o banco pelo nome que a pessoa deu ao cartão.
///
/// Fica à parte das cores porque é outra conversa: lá se escolhe um tom, aqui
/// se lê um texto. Interno ao pacote; o que se usa é `CajuiCardSkin.guess`.
abstract final class CardSkinNames {
  /// Os jeitos de escrever cada banco, por slug. Cada jeito é uma sequência de
  /// palavras inteiras, já sem acento e em minúsculas.
  static const Map<String, List<String>> _names = {
    'nubank': ['nubank', 'nu bank', 'nu'],
    'neon': ['neon'],
    'itau': ['itau', 'itaucard'],
    'mercadopago': ['mercado pago', 'mercadopago'],
    'inter': ['inter'],
    'c6': ['c6', 'c6bank'],
    'picpay': ['picpay', 'pic pay'],
    'santander': ['santander'],
    'bradesco': ['bradesco', 'bradescard'],
    'bb': ['banco do brasil', 'bb', 'ourocard'],
    'caixa': ['caixa'],
    'will': ['will', 'willbank'],
    'pagbank': ['pagbank', 'pag bank', 'pagseguro'],
    'next': ['next'],
    'btg': ['btg'],
    'xp': ['xp'],
    'sicoob': ['sicoob'],
    'sicredi': ['sicredi'],
    'digio': ['digio'],
  };

  static const Map<String, String> _plain = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ü': 'u',
    'ç': 'c',
  };

  /// O slug do banco que aparece em [name], ou nulo. Com dois bancos no mesmo
  /// nome, vale o que vem primeiro: é como a pessoa costuma chamar o cartão.
  static String? slugIn(String name) {
    final text = _words(name);
    String? found;
    var first = text.length;
    for (final MapEntry(key: slug, value: spellings) in _names.entries) {
      final at = _firstOf(spellings, text);
      if (at < 0 || at >= first) continue;
      first = at;
      found = slug;
    }
    return found;
  }

  /// Onde começa a primeira das grafias, ou -1. O espaço dos dois lados é o
  /// que exige a palavra inteira.
  static int _firstOf(List<String> spellings, String text) {
    final places = [
      for (final spelling in spellings) text.indexOf(' $spelling '),
    ].where((at) => at >= 0).toList()..sort();
    return places.firstOrNull ?? -1;
  }

  /// O texto só com letras e números simples, com um espaço entre as palavras
  /// e um em cada ponta. O acento que vem solto, depois da letra, é o jeito
  /// como alguns teclados escrevem "ú": sai sem partir a palavra.
  static String _words(String name) {
    final plain = name
        .toLowerCase()
        .replaceAll(RegExp('[\u0300-\u036f]'), '')
        .split('')
        .map((letter) => _plain[letter] ?? letter)
        .join();
    return ' ${plain.replaceAll(RegExp('[^a-z0-9]+'), ' ').trim()} ';
  }
}
