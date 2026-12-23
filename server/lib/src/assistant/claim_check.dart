/// Acha, no texto da IA, a afirmação de que algo foi gravado (RN-1156).
///
/// Em 23/12/2026, no celular, a Juju respondeu "Registrei seu salário" sem
/// chamar ferramenta nenhuma: o texto dizia uma coisa e o livro, outra. O
/// texto da IA não é prova de nada; quem sabe se gravou é o servidor. Aqui
/// só se reconhece a afirmação, e o laço a compara com o que foi feito.
abstract final class ClaimCheck {
  /// "Lancei", "registrei": o que ela diz ter feito. "Não lancei" é o
  /// contrário, e não conta.
  static final _did = RegExp(
    r'(?<!\p{L})(?<!não )(?<!nem )(?:lancei|registrei|anotei|corrigi|paguei|'
    'marquei|criei|cancelei|desfiz|guardei|atualizei|mudei|troquei|abati|'
    'apaguei|removi|excluí|incluí|ajustei|salvei|adicionei|defini|encerrei|'
    r'coloquei|liguei)(?!\p{L})',
    unicode: true,
  );

  /// "Anotado.", "Feito:", no começo da frase. Sem a pontuação seria outra
  /// coisa: "Lançado em 12/12" é a descrição de um gasto.
  static final _finished = RegExp(
    '^(?:feito|anotado|registrado|lançado|corrigido|salvo|guardado)'
    r'\s*[.,:!]',
  );

  /// O que está entre aspas é fala da pessoa ou nome de botão: "quando
  /// pagar, diga 'paguei a luz'" não afirma nada.
  static final _quoted = RegExp('"[^"]*"|“[^”]*”|\'[^\']*\'');

  static final _end = RegExp(r'(?<=[.!?])\s+|\n+');

  /// Se [text] afirma que gravou alguma coisa.
  static bool isIn(String text) => text
      .toLowerCase()
      .replaceAll(_quoted, '')
      .split(_end)
      .map((sentence) => sentence.trim())
      .where((sentence) => !sentence.endsWith('?'))
      .any((said) => _did.hasMatch(said) || _finished.hasMatch(said));
}
