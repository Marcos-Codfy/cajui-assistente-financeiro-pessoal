import 'dart:math';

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

  /// "08/12", "8/12/2026". A parcela "3/12" não é 3 de dezembro.
  static final _date = RegExp(
    r'(?<![\d/])(?<!parcelas? )(0?[1-9]|[12]\d|3[01])/(0[1-9]|1[0-2])(?:/(\d{4}))?(?![\d/])',
    caseSensitive: false,
  );

  static const _months = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  /// O travessão no meio da frase e os parênteses: para o ouvido, pausas.
  static final _aside = RegExp(r'\s+[—–]\s+|\s*\(|\)');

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
    spoken = spoken.replaceAllMapped(_date, _dateWords);
    spoken = spoken.replaceAllMapped(_aside, _pause);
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

  /// Se [piece] é linha de lista ("- Luz R$ 120"): na fala aos pedaços,
  /// a lista encerra a parte falada, como em [forEar].
  static bool startsList(String piece) => _bullet.hasMatch(piece);

  /// O que ainda falta dizer de [text] para o ouvido, depois que as frases
  /// [said] já foram ditas aos pedaços, enquanto a resposta chegava (BL-138,
  /// 07/12/2026): as frases que faltam até [earSentences] e o aviso de que o
  /// resto está na tela. Vazio quando não falta nada.
  ///
  /// `null` quando [said] não é o começo de [text]: a resposta foi refeita
  /// no caminho, e o que já se ouviu fica como está — emendar a resposta
  /// nova na velha diria coisa sem sentido.
  static String? restForEar(String text, List<String> said) {
    final lines = text.split('\n');
    final head = lines.takeWhile((line) => !_bullet.hasMatch(line)).toList();
    final spoken = of(head.join('\n'));
    final heard = of(said.join('\n'));
    if (!_flat(spoken).startsWith(_flat(heard))) return null;
    final sentences = _sentencesOf(spoken);
    // Conta pelos pedaços ditos, e não pelos pontos: "1.500 lançamentos."
    // é uma frase só, e contar pontos passava de [earSentences] e quebrava
    // a conta (revisão de 07/12/2026).
    final done = said.length;
    final missing = sentences.skip(done).take(max(0, earSentences - done));
    final cut = sentences.length > earSentences || head.length < lines.length;
    return [...missing, if (cut) onScreen].join(' ');
  }

  static List<String> _sentencesOf(String spoken) {
    final found = [
      for (final match in _sentence.allMatches(spoken)) match[0]!.trim(),
    ];
    return found.isEmpty && spoken.isNotEmpty ? [spoken] : found;
  }

  /// Sem espaços repetidos: a mesma frase chega com espaçamento diferente
  /// aos pedaços e inteira.
  static String _flat(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Uma frase: até o ponto, a exclamação ou a interrogação seguidos de
  /// espaço ou do fim — "1.500 lançamentos." é uma frase só, como a porta
  /// do servidor corta (revisão de 07/12/2026).
  static final _sentence = RegExp(r'\S.*?[.!?]+(?=\s|$)');

  static String _moneyWords(Match match) {
    final reais = int.parse(match.group(2)!.replaceAll('.', ''));
    final cents = int.parse(match.group(3) ?? '0');
    final value = Money.fromCents(reais * 100 + cents);
    final words = MoneyWords.brl(value);
    return match.group(1) == null ? words : 'menos $words';
  }

  /// Vírgula onde a pessoa tomaria ar. O parêntese que fecha antes de outra
  /// pontuação, ou no fim, não precisa de mais uma.
  static String _pause(Match match) {
    if (match[0] != ')') return ', ';
    final rest = match.input.substring(match.end).trimLeft();
    return rest.isEmpty || '.!?:;,'.contains(rest[0]) ? '' : ',';
  }

  static String _dateWords(Match match) {
    final day = int.parse(match.group(1)!);
    final said = day == 1 ? 'primeiro' : MoneyWords.number(day);
    final month = _months[int.parse(match.group(2)!) - 1];
    final year = match.group(3);
    if (year == null) return '$said de $month';
    return '$said de $month de ${MoneyWords.number(int.parse(year))}';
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
