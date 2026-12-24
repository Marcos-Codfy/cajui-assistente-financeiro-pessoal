import 'package:meta/meta.dart';

/// Uma pergunta como ela foi feita, inteira: perguntar de novo depois de uma
/// falha repete esta mesma, e não só o texto. Antes, a repetição de uma
/// pergunta falada voltava muda e com a resposta comprida da tela.
@immutable
final class AssistantQuestion {
  /// Cria a pergunta [text], identificada por [id].
  const new({
    required this.id,
    required this.text,
    this.byVoice = false,
    this.voiceTalk = false,
    this.proposalId,
  });

  /// O identificador que vai com o pedido: a repetição recebe do servidor o
  /// mesmo resultado, sem lançar duas vezes.
  final String id;

  /// O que foi perguntado.
  final String text;

  /// Se foi falada: a resposta volta falada (BL-135).
  final bool byVoice;

  /// Se veio da conversa por voz: a resposta vem curta, para o ouvido
  /// (BL-139).
  final bool voiceTalk;

  /// A proposta que esta frase responde, quando veio do botão dela.
  final String? proposalId;
}
