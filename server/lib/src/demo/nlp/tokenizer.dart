import 'package:server/src/demo/demo_text.dart';

/// Quebra a frase em palavras e tira as palavras vazias.
///
/// Palavra vazia é a que aparece em quase toda frase e não ajuda a separar um
/// pedido do outro ("o", "de", "no"). A lista é curta de propósito: palavras
/// que costumam ser vazias em listas prontas, como "que", "quanto", "era",
/// "foi" e "não", aqui decidem o pedido ("era 15" corrige; "quanto sobra?"
/// pergunta), e ficam.
final class Tokenizer {
  /// Cria o tokenizador com a lista de palavras vazias [stopwords].
  const new({this.stopwords = defaultStopwords});

  /// As palavras que não entram como termo.
  final Set<String> stopwords;

  /// As palavras vazias padrão, já sem acento.
  static const defaultStopwords = {
    'a', 'o', 'as', 'os', 'um', 'uma', 'uns', 'umas', //
    'de', 'do', 'da', 'dos', 'das', 'no', 'na', 'nos', 'nas', 'em', //
    'ao', 'aos', 'e', 'ou', 'com', 'pelo', 'pela', 'por', //
    'para', 'pra', 'pro', 'me', 'eu', 'meu', 'minha', 'meus', 'minhas', //
    'se', 'te', 'lhe', 'isso', 'esse', 'essa', 'este', 'esta', 'aqui', //
    'ai', 'la', 'ja', 'mais', 'ne', 'tipo', 'juju', 'cajui', 'mim', //
  };

  static final _split = RegExp('[^a-z0-9]+');

  /// Todas as palavras de [text], em minúsculas e sem acento.
  List<String> words(String text) => [
    for (final word in DemoText.plain(text).split(_split))
      if (word.isNotEmpty) word,
  ];

  /// As palavras de [text] que contam: sem as vazias.
  List<String> contentWords(String text) => [
    for (final word in words(text))
      if (!stopwords.contains(word)) word,
  ];
}
