import 'dart:async';
import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/http/error_response.dart';
import 'package:shelf/shelf.dart';

/// A resposta da Juju aos pedaços, para a conversa por voz (BL-138,
/// 07/12/2026).
///
/// Uma linha de JSON por acontecimento (`application/x-ndjson`):
/// `{"piece": "..."}` para cada frase já conferida, `{"reset": true}` quando
/// as frases soltas eram de uma rodada que pediu ferramentas, e por último
/// `{"answer": {...}}`, a mesma resposta da rota de sempre, ou
/// `{"error": {...}}`, o mesmo `ApiError`. O tipo de conteúdo é de
/// propósito fora da lista que o proxy comprime: compressão junta os
/// pedaços até encher um bloco, e a frase chegaria atrasada.
abstract final class AssistantStream {
  /// O tipo de conteúdo das linhas.
  static const contentType = 'application/x-ndjson; charset=utf-8';

  /// Responde já, com o corpo aberto, e vai escrevendo enquanto [run]
  /// trabalha. [run] recebe quem manda cada frase.
  static Response respond(
    Request request,
    Future<AssistantOutcome> Function(
      void Function(String piece) onPiece,
      void Function() onReset,
    )
    run,
  ) {
    final lines = StreamController<List<int>>();
    void send(Map<String, Object?> event) =>
        lines.add(utf8.encode('${jsonEncode(event)}\n'));
    unawaited(_write(request, run, send, lines));
    return Response.ok(
      lines.stream,
      headers: {'content-type': contentType, 'cache-control': 'no-store'},
      // Cada linha sai na hora, sem esperar o buffer do servidor encher.
      context: {'shelf.io.buffer_output': false},
    );
  }

  static Future<void> _write(
    Request request,
    Future<AssistantOutcome> Function(
      void Function(String piece) onPiece,
      void Function() onReset,
    )
    run,
    void Function(Map<String, Object?> event) send,
    StreamController<List<int>> lines,
  ) async {
    try {
      final outcome = await run(
        (piece) => send({'piece': piece}),
        () => send({'reset': true}),
      );
      send(_last(request, outcome));
    } on Object {
      // O corpo já está aberto: a falha só pode ir como a última linha.
      send(_error(request, ErrorCode.ai01, null));
    } finally {
      await lines.close();
    }
  }

  static Map<String, Object?> _last(Request request, AssistantOutcome outcome) {
    final (answer, error) = (outcome.answer, outcome.error);
    if (answer != null && error == null) return {'answer': answer.toJson()};
    return _error(request, error ?? ErrorCode.ai01, outcome.retryAfterSeconds);
  }

  static Map<String, Object?> _error(
    Request request,
    ErrorCode code,
    int? retryAfterSeconds,
  ) => ApiError(
    code: code,
    ref: Responses.refOf(request),
    retryAfterSeconds: retryAfterSeconds,
  ).toJson();
}
