import 'package:server/src/demo/demo_text.dart';

/// Tira da frase o nome de um item do cadastro: "Arara" em "cadastra o cartão
/// Arara, fecha dia 3".
///
/// O nome começa depois de uma palavra-âncora ("cartão", "comprei") e vai até
/// a primeira palavra que já fala de outra coisa: um número, uma vírgula,
/// "fecha", "vence", "todo".
abstract final class ItemName {
  static final _token = RegExp(r"[\p{L}\d&'-]+|[^\s]", unicode: true);

  /// O que pode vir entre a âncora e o nome.
  static const _lead = {
    'o', 'a', 'os', 'as', 'um', 'uma', 'meu', 'minha', 'novo', 'nova', //
    'de', 'do', 'da', 'credito', 'chamado', 'chamada', 'conta', 'fixa', //
    'assinatura', 'mensal', 'cartao', 'se', 'agora', //
  };

  /// O que encerra o nome.
  static const _stop = {
    'que', 'fecha', 'fechando', 'fechamento', 'vence', 'vencendo', //
    'vencimento', 'com', 'limite', 'em', 'no', 'na', 'por', 'todo', 'toda', //
    'dia', 'ja', 'para', 'pra', 'parcela', 'parcelas', 'valor', 'custa', //
    'reais', 'mensais', 'cadastra', 'mil', 'eh', 'antes', 'pago', //
  };

  /// Ligam palavras de um nome ("Loja do Zeca"), e não o encerram nem o
  /// terminam.
  static const _joints = {'de', 'do', 'da', 'dos', 'das', 'e', 'o', 'a'};

  static const _maxWords = 5;

  /// O nome depois da primeira [anchor] de [text], com maiúscula no começo;
  /// `null` quando não há nome.
  static String? after(RegExp anchor, String text) {
    final match = anchor.firstMatch(DemoText.plain(text));
    if (match == null) return null;
    final words = <String>[];
    for (final token in _token.allMatches(text.substring(match.end))) {
      final word = token[0]!;
      final plain = DemoText.plain(word);
      if (words.isEmpty && _lead.contains(plain)) continue;
      if (_ends(plain) || words.length == _maxWords) break;
      words.add(word);
    }
    while (words.isNotEmpty && _joints.contains(DemoText.plain(words.last))) {
      words.removeLast();
    }
    if (words.isEmpty) return null;
    final name = words.join(' ');
    return name[0].toUpperCase() + name.substring(1);
  }

  static bool _ends(String plain) =>
      _stop.contains(plain) || !RegExp('^[a-z]').hasMatch(plain);
}
