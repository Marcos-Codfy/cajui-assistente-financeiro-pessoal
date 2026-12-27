import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:flutter/foundation.dart';

/// O que a pessoa faz com uma ficha da conversa. A conversa escrita e a
/// conversa por voz respondem por caminhos diferentes, e a ficha é a mesma.
@immutable
final class ProposalAnswers {
  /// Cria as respostas.
  const new({required this.onFill, required this.onSettle, this.busyId});

  /// O sim, como o servidor o lê.
  static const yes = 'Sim';

  /// O não.
  static const no = 'Não';

  /// Preenche os campos de uma ficha.
  final void Function(String proposalId, Map<String, Object> values) onFill;

  /// Responde [yes] ou [no] a uma ficha, ou ao conjunto.
  final void Function(String proposalId, String answer) onSettle;

  /// A ficha, ou o conjunto, com um toque a caminho.
  final String? busyId;

  /// Se nenhum toque está a caminho.
  bool get isIdle => busyId == null;

  /// O verbo do botão que confirma [proposal].
  static String verbOf(AssistantProposal proposal) => switch (proposal.action) {
    'apagar' => 'Apagar',
    'corrigir' => 'Corrigir',
    _ => 'Guardar',
  };
}
