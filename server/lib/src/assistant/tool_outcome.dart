import 'dart:convert';

import 'package:meta/meta.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/proposal/proposal.dart';

/// O que uma ferramenta devolveu: o resultado, em JSON, que volta ao modelo
/// — e, quando ela mexeu no livro, a ação para o app saber.
@immutable
final class ToolOutcome {
  const new _(this.result, {this.action, this.proposal});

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

  /// O resultado, como o modelo o recebe.
  final Map<String, Object?> result;

  /// A mudança no livro, se houve.
  final AssistantAction? action;

  /// A mudança que espera o sim, se houve.
  final Proposal? proposal;

  /// O resultado em texto, que é o que volta na mensagem da ferramenta.
  String get json => jsonEncode(result);
}
