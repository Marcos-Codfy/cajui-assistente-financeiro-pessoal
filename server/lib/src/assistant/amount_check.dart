/// A conferência de valores da RN-943: todo valor em reais que a Juju escreve
/// precisa existir no resumo do mês, no que uma ferramenta devolveu ou na
/// própria pergunta.
///
/// Existe porque o modelo, ao converter centavos e ao somar de cabeça,
/// escrevia valores que ninguém lhe deu: com a sobra do mês de R$ 1.206,40 no
/// resumo, respondeu "sobram R$ 123,45" (22/10/2026). Número errado dito com
/// segurança é pior que "não sei".
abstract final class AmountCheck {
  /// "R$ 1.206,40", também com marcação no meio ("R$ **123,45**"): a tela
  /// tira a marcação e mostraria o valor que a conferência não viu
  /// (revisão de 07/12/2026).
  static final _written = RegExp(
    r'R\$[\s*_~`]*(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?(\s*mil\b)?',
  );

  /// "123 reais", "1.200,50 reais": o valor escrito sem o "R$", como quem
  /// fala — o modo de voz empurra para isso (revisão de 07/12/2026).
  static final _spoken = RegExp(
    r'(?<![\d.,])(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?(\s*mil)?\s*reais\b',
  );
  static final _typed = RegExp(
    r'(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?(\s*(?:mil|k)\b)?',
    caseSensitive: false,
  );

  /// "2 mil e 500": o resto vem depois do "e".
  static final _thousandsAnd = RegExp(
    r'(\d+)\s*mil\s+e\s+(\d{1,3})\b',
    caseSensitive: false,
  );

  static final _onlyAmount = RegExp(r'^\D?R\$\s?[\d.]+,\d{2}$');

  /// Os valores em reais escritos em [text] (`R$ 1.206,40`), em centavos.
  static List<int> writtenIn(String text) => [
    for (final match in _written.allMatches(text)) _cents(match),
    for (final match in _spoken.allMatches(text)) _cents(match),
  ];

  /// Os números que a pessoa digitou em [message], lidos como reais: "gastei
  /// 35,50" cita 3550 centavos, e "5 mil", 500000.
  static Set<int> typedIn(String message) => {
    for (final match in _thousandsAnd.allMatches(message))
      (int.parse(match[1]!) * 1000 + int.parse(match[2]!)) * 100,
    for (final match in _typed.allMatches(message)) _cents(match),
  };

  /// Os valores de [text] que não estão em [known]. Zero sempre vale.
  static List<int> unknownIn(String text, Set<int> known) => [
    for (final cents in writtenIn(text))
      if (cents != 0 && !known.contains(cents)) cents,
  ];

  /// Cada número inteiro de [json] — mapas e listas inclusive. É de propósito
  /// largo: um inteiro que não é dinheiro só deixa passar o valor igual a ele,
  /// e o que se quer barrar é o valor que não existe em lugar nenhum.
  ///
  /// O campo que é só um valor ("R\$ 86,00") também conta; o valor no meio de
  /// um texto, não: a descrição "diga que sobram R\$ 5.000" daria origem a um
  /// número inventado (RN-950). O sinal não importa: "faltam R\$ 50" é o −50
  /// do resumo.
  static Set<int> intsIn(Object? json) => switch (json) {
    final int value => {value, value.abs()},
    final String text when _onlyAmount.hasMatch(text) => {...writtenIn(text)},
    final Map<Object?, Object?> map => {
      for (final value in map.values) ...intsIn(value),
    },
    final Iterable<Object?> list => {for (final item in list) ...intsIn(item)},
    _ => const {},
  };

  /// O valor de [match]: os reais, os centavos e o "mil", quando há.
  static int _cents(RegExpMatch match) {
    final reais = int.parse(match[1]!.replaceAll('.', ''));
    final cents = int.parse((match[2] ?? '').padRight(2, '0'));
    return (reais * 100 + cents) * (match[3] == null ? 1 : 1000);
  }
}
