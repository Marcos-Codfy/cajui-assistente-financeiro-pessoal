import 'package:server/src/demo/demo_text.dart';
import 'package:server/src/demo/nlp/amount_extractor.dart';
import 'package:server/src/demo/nlp/date_reader.dart';
import 'package:server/src/demo/nlp/portuguese_stemmer.dart';
import 'package:server/src/demo/nlp/tokenizer.dart';

/// Transforma a frase nos termos que os classificadores contam.
///
/// Os termos são os radicais das palavras que contam, mais três marcas que
/// resumem o que a frase tem e que uma palavra sozinha não diz: `#valor` (a
/// frase cita dinheiro), `#pergunta` (termina em "?" ou começa perguntando) e
/// `#data` ("ontem", "dia 5"). O número em si vira `#num`: "gastei 12" e
/// "gastei 45" são o mesmo pedido.
///
/// Com [subwords], cada radical também entra em pedaços de 3 letras
/// (`~pag`, `~aga`): palavras de família parecida que o radical não junta,
/// como "pagaram" e "pagamento", passam a dividir alguns termos.
final class FeatureExtractor {
  /// Cria o extrator com o [tokenizer].
  const new({this.tokenizer = const Tokenizer(), this.subwords = false});

  /// Quem quebra a frase em palavras.
  final Tokenizer tokenizer;

  /// Se os radicais também entram em pedaços de 3 letras.
  final bool subwords;

  static final _question = RegExp(
    '^(quanto|quanta|quantos|quantas|qual|quais|quando|onde|como'
    r'|o que|por que|porque|cade)\b',
  );
  static final _number = RegExp(r'^\d+$');

  /// Os termos de [text].
  List<String> of(String text) {
    final plain = DemoText.plain(text).trim();
    final stems = [
      for (final word in tokenizer.contentWords(text))
        if (_number.hasMatch(word)) '#num' else PortugueseStemmer.stem(word),
    ];
    return [
      ...stems,
      if (subwords)
        for (final stem in stems)
          for (var i = 0; i + 3 <= stem.length && stem[0] != '#'; i++)
            '~${stem.substring(i, i + 3)}',
      if (AmountExtractor.first(text) != null) '#valor',
      if (plain.contains('?') || _question.hasMatch(plain)) '#pergunta',
      if (DateReader.mentions(text)) '#data',
    ];
  }
}
