import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:meta/meta.dart';

/// Os estados da tela do assistente. A tela faz `switch` exaustivo (ADR-002).
@immutable
sealed class AssistantState {
  const new();
}

/// A conversa: as trocas já feitas e, se houver, a pergunta à espera.
final class AssistantTalking extends AssistantState {
  /// Cria a conversa.
  const new({this.exchanges = const [], this.pending, this.partial = ''});

  /// As trocas, da mais antiga para a mais nova: a pergunta e o que voltou.
  final List<(String question, AssistantReply reply)> exchanges;

  /// A pergunta que espera resposta.
  final String? pending;

  /// O que já chegou da resposta de [pending]: só frases que o servidor já
  /// conferiu (RN-946).
  final String partial;

  /// A resposta mais recente, ou `null` na conversa que ainda não teve uma.
  AssistantReply? get lastReply => exchanges.isEmpty ? null : exchanges.last.$2;

  /// Se a última resposta espera um "Guardar": com a ficha aberta, as
  /// sugestões de assunto só a empurrariam para fora da vista.
  bool get isConfirming => switch (lastReply) {
    AssistantAnswered(:final proposals) => proposals.isNotEmpty,
    _ => false,
  };

  /// Se há pergunta esperando.
  bool get isWaiting => pending != null;

  /// A mesma conversa, esperando a resposta de [question].
  AssistantTalking asking(String question) =>
      AssistantTalking(exchanges: exchanges, pending: question);

  /// A mesma espera, com [text] já na tela. Vazio volta aos três pontos.
  AssistantTalking arriving(String text) =>
      AssistantTalking(exchanges: exchanges, pending: pending, partial: text);

  /// A mesma conversa, com a troca [question] → [reply] no fim.
  AssistantTalking answered(String question, AssistantReply reply) =>
      AssistantTalking(exchanges: [...exchanges, (question, reply)]);

  /// A mesma conversa, com a resposta da troca [index] trocada por [reply].
  AssistantTalking replacing(int index, AssistantReply reply) =>
      AssistantTalking(
        exchanges: [
          for (final (i, (question, old)) in exchanges.indexed)
            (question, i == index ? reply : old),
        ],
        pending: pending,
        partial: partial,
      );

  /// A mesma conversa sem a última troca, para perguntar de novo.
  AssistantTalking withoutLast() =>
      AssistantTalking(exchanges: exchanges.sublist(0, exchanges.length - 1));
}
