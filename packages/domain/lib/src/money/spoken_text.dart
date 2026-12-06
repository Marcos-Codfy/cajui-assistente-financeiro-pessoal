import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/money_words.dart';

/// A resposta da Juju escrita para ser falada (BL-135).
///
/// O texto da tela tem "R$ 1.240,50", "72%", negrito em asterisco e
/// marcador de lista. Lido assim, o sintetizador soletra símbolos. Aqui o
/// valor vira reais por extenso, o percentual vira "por cento", e a
/// marcação some.
abstract final class SpokenText {
  /// "R$ 1.240,50", "R$ 1500,00", "R$45", "-R$ 8,90". O sinal só conta
  /// colado no "R$": o hífen do marcador de lista ("- R$ 120") e o do
  /// travessão ("Mercado - R$ 120") não são "menos" (auditoria de 06/12).
  static final _money = RegExp(
    r'(?<![\w-])(-)?R\$\s?(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{2}))?',
  );

  /// "72%", "7,5%".
  static final _percent = RegExp(r'(\d+)(?:,(\d+))?\s?%');

  /// Asterisco, sublinhado, cerquilha e crase da marcação.
  static final _markup = RegExp('[*_#`]+');

  /// O marcador no começo da linha: "- ", "• ", "1. ".
  static final _bullet = RegExp(r'^\s*(?:[-•]|\d+\.)\s+', multiLine: true);

  /// Emoji e símbolos pictográficos.
  static final _emoji = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]',
    unicode: true,
  );

  /// [text] pronto para a voz.
  static String of(String text) {
    // O marcador sai antes do valor: o hífen dele não é sinal de menos.
    var spoken = text.replaceAll(_bullet, '');
    spoken = spoken.replaceAllMapped(_money, _moneyWords);
    spoken = spoken.replaceAllMapped(_percent, _percentWords);
    spoken = spoken.replaceAll(_markup, '').replaceAll(_emoji, '');
    // Cada linha é uma frase: a voz faz a pausa no ponto.
    return spoken
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => RegExp(r'[.!?:;,]$').hasMatch(line) ? line : '$line.')
        .join(' ');
  }

  /// Quantas frases a voz diz antes de mandar ler o resto na tela.
  static const earSentences = 2;

  /// A frase que fecha a versão curta.
  static const onScreen = 'Os detalhes estão na tela.';

  /// [text] para o ouvido: as primeiras [earSentences] frases, e o aviso de
  /// que o resto está na tela. Ouvir uma lista de dez lançamentos cansa; ler
  /// cansa menos. Lista e tabela nunca são faladas: a primeira linha que
  /// começa com marcador encerra a parte falada.
  static String forEar(String text) {
    final lines = text.split('\n');
    final head = lines.takeWhile((line) => !_bullet.hasMatch(line)).toList();
    final spoken = of(head.join('\n'));
    final sentences = [
      for (final match in _sentence.allMatches(spoken)) match[0]!.trim(),
    ];
    // Sem ponto final ("Faltam pagar:"), o que vem antes da lista é a frase.
    final kept = sentences.isEmpty
        ? spoken
        : sentences.take(earSentences).join(' ');
    final cut = sentences.length > earSentences || head.length < lines.length;
    if (kept.isEmpty) return of(text);
    return cut ? '$kept $onScreen' : kept;
  }

  /// Uma frase: até o ponto, a exclamação ou a interrogação.
  static final _sentence = RegExp('[^.!?]+[.!?]+');

  static String _moneyWords(Match match) {
    final reais = int.parse(match.group(2)!.replaceAll('.', ''));
    final cents = int.parse(match.group(3) ?? '0');
    final value = Money.fromCents(reais * 100 + cents);
    final words = MoneyWords.brl(value);
    return match.group(1) == null ? words : 'menos $words';
  }

  static String _percentWords(Match match) {
    final whole = MoneyWords.number(int.parse(match.group(1)!));
    final part = match.group(2);
    if (part == null) return '$whole por cento';
    // "7,05%": o zero da frente conta, então os dígitos vão um a um.
    final decimals = part.startsWith('0')
        ? part.split('').map((d) => MoneyWords.number(int.parse(d))).join(' ')
        : MoneyWords.number(int.parse(part));
    return '$whole vírgula $decimals por cento';
  }
}
