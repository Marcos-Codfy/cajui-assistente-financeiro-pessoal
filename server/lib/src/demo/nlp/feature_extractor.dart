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
final class FeatureExtractor {
  /// Cria o extrator com o [tokenizer].
  const new({this.tokenizer = const Tokenizer()});

  /// Quem quebra a frase em palavras.
  final Tokenizer tokenizer;

  static final _question = RegExp(
    '^(quanto|quanta|quantos|quantas|qual|quais|quando|onde|como'
    r'|o que|por que|porque|cade)\b',
  );
  static final _number = RegExp(r'^\d+$');

  /// Os termos de [text].
  List<String> of(String text) {
    final plain = DemoText.plain(text).trim();
    return [
      for (final word in tokenizer.contentWords(text))
        if (_number.hasMatch(word)) '#num' else PortugueseStemmer.stem(word),
      if (AmountExtractor.first(text) != null) '#valor',
      if (plain.contains('?') || _question.hasMatch(plain)) '#pergunta',
      if (DateReader.mentions(text)) '#data',
    ];
  }
}
