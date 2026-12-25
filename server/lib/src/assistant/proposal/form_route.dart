import 'package:api_contract/api_contract.dart';
import 'package:server/src/assistant/proposal/proposal_desk.dart';
import 'package:server/src/auth/authenticate.dart';
import 'package:server/src/auth/session_scope.dart';
import 'package:server/src/http/error_response.dart';
import 'package:server/src/http/request_body.dart';
import 'package:shelf/shelf.dart';

/// O toque num campo da ficha (RN-1202): não passa pela IA e não grava. A
/// resposta é a proposta refeita.
final class FormRoute {
  /// Cria a rota sobre a mesa de propostas; sem ela, a Juju está desligada.
  const new(this._desk);

  final ProposalDesk? _desk;

  static const _maxId = 64;
  static const _maxFields = 8;
  static const _maxText = 80;

  /// Atende [request]. A sessão da web só consulta, e não tem ficha.
  Future<Response> call(Request request) =>
      RequestBody.handle(request, _read, (filled) async {
        final session = Authenticate.sessionOf(request);
        final desk = _desk;
        if (desk == null || session.scope == SessionScope.webReadOnly) {
          return Responses.error(request, ErrorCode.ai01);
        }
        final (:answer, written: _) = desk.fill(
          session.deviceId,
          filled.proposalId,
          filled.values,
        );
        return Responses.json(answer.toJson());
      });

  /// Os campos preenchidos, por nome: texto curto ou número inteiro. O resto é
  /// descartado, e a mesa recusa o que ficar vazio.
  static ({String proposalId, Map<String, Object?> values}) _read(Object? raw) {
    final body = JsonReader(raw, allowed: const {'proposalId', 'values'});
    final values = raw is Map ? raw['values'] : null;
    return (
      proposalId: body.string('proposalId', maxLength: _maxId),
      values: {
        if (values is Map)
          for (final MapEntry(:key, :value) in values.entries.take(_maxFields))
            if (value is int || value is String && value.length <= _maxText)
              '$key': value,
      },
    );
  }
}
