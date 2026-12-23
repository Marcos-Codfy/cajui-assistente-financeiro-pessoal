/// Se a resposta da Juju termina pedindo um sim ou um não.
///
/// "Sim" e "Não" apareciam em qualquer resposta terminada em interrogação,
/// inclusive em "Qual das duas contas?", que nenhum dos dois responde. A
/// regra agora é estreita de propósito: na dúvida, sem botão, porque digitar
/// a resposta sempre funciona, e um "Sim" fora de lugar lança errado.
abstract final class ConfirmationAsk {
  /// Pergunta aberta: não se responde com sim. "Como" e "o que" só contam no
  /// começo, porque no meio costumam ser outra coisa: "lanço como parcela?".
  static final _open = RegExp(
    r'(?<!\p{L})(?:qual|quais|quanto|quanta|quantos|quantas|quando|onde|quem|'
    'que (?:dia|valor|conta|categoria|cartão|mês|forma|tipo|nome))'
    r'(?!\p{L})|^(?:e |mas )?(?:como|o que|por que)(?!\p{L})',
    unicode: true,
  );

  /// "ou" que oferece alternativa; "ou não" continua sendo sim ou não.
  static final _choice = RegExp(
    r'(?<!\p{L})ou(?! não)(?!\p{L})',
    unicode: true,
  );

  /// O que a Juju diz quando propõe algo e espera confirmação.
  static final _proposal = RegExp(
    r'(?<!\p{L})(?:posso|pode ser|podemos|quer|confirma|confirmo|'
    'lanço|marco|cancelo|registro|abato|troco|corrijo|apago|tiro|mudo|desfaço|'
    'coloco|anoto|certo|correto|combinado|é isso|está certo|tudo bem|'
    'é outro (?:gasto|recebimento|lançamento|pagamento)|é o mesmo|'
    r'é (?:esse|este|aquele))(?!\p{L})',
    unicode: true,
  );

  /// O ponto de "R$ 1.800,00" não termina frase: depois dele vem número.
  static final _end = RegExp(r'(?<=[.!?])\s+|\n+');

  /// Se [text] pede confirmação de sim ou não.
  static bool isIn(String text) {
    final sentences = [
      for (final part in text.toLowerCase().split(_end))
        if (part.trim() case final sentence when sentence.isNotEmpty) sentence,
    ];
    if (sentences.isEmpty || !sentences.last.endsWith('?')) return false;
    // "Qual conta? Confirma para mim?": o sim não responde a primeira.
    final asked = sentences.where((sentence) => sentence.endsWith('?'));
    if (asked.any(_isOpen)) return false;
    return _proposal.hasMatch(sentences.last);
  }

  static bool _isOpen(String sentence) =>
      _open.hasMatch(sentence) || _choice.hasMatch(sentence);
}
