import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/money_words.dart';

/// A resposta da Juju escrita para ser falada (BL-135).
///
/// O texto da tela tem "R$ 1.240,50", "72%", negrito em asterisco e
/// marcador de lista. Lido assim, o sintetizador soletra símbolos. Aqui o
/// valor vira reais por extenso, o percentual vira "por cento", e a
/// marcação some.
abstract final class SpokenText {
  /// "R$ 1.240,50", "R$45", "-R$ 8,90".
  static final _money = RegExp(
    r'(-\s?)?R\$\s?(\d{1,3}(?:\.\d{3})*|\d+)(?:,(\d{2}))?',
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
    var spoken = text.replaceAllMapped(_money, _moneyWords);
    spoken = spoken.replaceAllMapped(_percent, _percentWords);
    spoken = spoken
        .replaceAll(_bullet, '')
        .replaceAll(_markup, '')
        .replaceAll(_emoji, '');
    // Cada linha é uma frase: a voz faz a pausa no ponto.
    return spoken
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => RegExp(r'[.!?:;,]$').hasMatch(line) ? line : '$line.')
        .join(' ');
  }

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
    return '$whole vírgula ${MoneyWords.number(int.parse(part))} por cento';
  }
}
