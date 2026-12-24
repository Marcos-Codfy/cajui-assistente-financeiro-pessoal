import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:meta/meta.dart';

/// O que voltou de uma pergunta ao assistente.
@immutable
sealed class AssistantReply {
  const new();
}

/// A resposta inteira, já conferida pelo servidor (RN-943).
final class AssistantAnswered extends AssistantReply {
  /// Cria a resposta [text], com o que foi feito em [actions].
  const new(
    this.text, {
    this.actions = const [],
    this.isFallback = false,
    this.proposal,
  });

  /// O texto. É mostrado como texto puro: nenhum endereço vira link (RN-948).
  final String text;

  /// O que o assistente fez no livro ao responder (ADR-021).
  final List<AssistantActionDone> actions;

  /// Se é a resposta de formato fixo, sem texto da IA.
  final bool isFallback;

  /// O cadastro que espera o sim da pessoa, quando há um.
  final AssistantProposal? proposal;
}

/// A pessoa parou a resposta no meio: fica o que já tinha aparecido, e o que
/// já tinha sido gravado, com o Desfazer. Parar não desfaz nada.
final class AssistantStopped extends AssistantReply {
  /// Cria a interrupção, com o texto [partial] que já estava na tela.
  const new({this.partial = '', this.actions = const []});

  /// As frases que já tinham chegado.
  final String partial;

  /// O que o assistente já tinha gravado quando parou.
  final List<AssistantActionDone> actions;
}

/// Não deu, pelo motivo [code] do catálogo: sem rede, IA fora do ar, pausa
/// pedida pelo provedor, teto de tokens.
final class AssistantFailed extends AssistantReply {
  /// Cria a falha de código [code].
  const new(this.code, {this.retryAfterSeconds});

  /// O código do catálogo.
  final ErrorCode code;

  /// Em quanto tempo dá para perguntar de novo, quando o erro traz contagem.
  final int? retryAfterSeconds;
}
