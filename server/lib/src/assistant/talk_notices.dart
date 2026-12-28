/// Os avisos que vão no cadastro conforme de onde vem a conversa.
abstract final class TalkNotices {
  /// O aviso que vai no cadastro quando a conversa vem da consulta pela web
  /// (RN-906). As instruções fixas não mudam — são o começo que a IA guarda
  /// em cache (RN-916) —, e sem o aviso a Juju diria que lançou o que não
  /// pôde lançar.
  static const consultOnly =
      'esta conversa vem da consulta pela web, que só lê. Você não lança, '
      'não cancela, não registra renda, não muda categoria e não mexe no '
      'cadastro daqui; se a '
      'pessoa pedir, diga numa frase que isso se faz no celular.';

  /// O aviso que vai no cadastro quando a pergunta vem da conversa por
  /// voz (BL-139, 07/12/2026): a resposta é ouvida, e ouvir cansa mais que
  /// ler. Vai no cadastro, e não nas instruções fixas, pelo mesmo motivo do
  /// aviso da consulta: o começo das instruções fica em cache (RN-916).
  static const voiceMode =
      'a pessoa está conversando por voz e vai ouvir a resposta. Responda em '
      'uma ou duas frases curtas, como quem fala: sem lista, sem tabela e só '
      'com os valores que respondem a pergunta. Escreva os valores como '
      r'sempre, em R$ 0,00, e nunca por extenso: quem lê em voz alta é o '
      'app. O detalhe ela lê na tela. Quando o resultado de uma ferramenta '
      'trouxer "ja_falado", ela já ouviu essa confirmação: não a repita. Se '
      'ela perguntou mais alguma coisa, responda; se não, diga em uma frase '
      'curta algo útil sobre isso, ou só "ok".';
}
