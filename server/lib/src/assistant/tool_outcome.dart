import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:meta/meta.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/proposal/proposal.dart';

/// O que uma ferramenta devolveu: o resultado, em JSON, que volta ao modelo
/// — e, quando ela mexeu no livro, a ação para o app saber.
@immutable
final class ToolOutcome {
  const new _(this.result, {this.action, this.proposal, this.piece, this.says});

  /// Deu certo, com [result]; [action] quando o livro mudou.
  const new done(Map<String, Object?> result, {AssistantAction? action})
    : this._(result, action: action);

  /// Não deu, pelo [reason]. O modelo lê o motivo e decide o que fazer.
  new failed(String reason) : this._({'erro': reason});

  /// Nada foi gravado: [proposal] espera o sim da pessoa (RN-1170).
  new proposed(Proposal proposal)
    : this._({
        'aguardando_confirmacao': true,
        ...proposal.toJson(),
      }, proposal: proposal);

  /// O app desenha ou faz [piece] (RN-1200). Com [says], a resposta já está
  /// escrita, e a IA não precisa de mais uma volta para redigi-la.
  const new shown(
    Map<String, Object?> result, {
    AnswerPiece? piece,
    String? says,
  }) : this._(result, piece: piece, says: says);

  /// O resultado, como o modelo o recebe.
  final Map<String, Object?> result;

  /// A mudança no livro, se houve.
  final AssistantAction? action;

  /// A mudança que espera o sim, se houve.
  final Proposal? proposal;

  /// O que o app desenha ou faz, se houver.
  final AnswerPiece? piece;

  /// A resposta pronta, quando não há o que a IA acrescentar.
  final String? says;

  /// O que dizer do cadastro que [call] pediu e que foi recusado; `null`
  /// quando deu certo ou quando não era um cadastro com nome.
  String? missed(ToolCall call) {
    final said = call.arguments;
    final name = said['nome'] ?? said['credor'] ?? said['descricao'];
    final refusal = result['erro'];
    if (refusal == null || name is! String) return null;
    return '$refusal'.startsWith('já existe')
        ? '$name já está no cadastro.'
        : 'Não consegui preparar $name.';
  }

  /// Se a ferramenta recusou o pedido.
  bool get isRefused => result.containsKey('erro');

  /// O resultado em texto, que é o que volta na mensagem da ferramenta.
  String get json => jsonEncode(result);
}
