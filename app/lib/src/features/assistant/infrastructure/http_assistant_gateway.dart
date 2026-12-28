import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/auth/infrastructure/cajui_api.dart';

/// O caminho até o assistente que fala com o servidor de verdade.
///
/// Sobe **só a pergunta** (RN-915) e traz o texto e o que o assistente fez
/// no livro (ADR-021). É curto porque o resto — contexto, chave da IA,
/// ferramentas — mora no servidor.
final class HttpAssistantGateway implements AssistantGateway {
  /// Cria o caminho sobre a API do Cajui.
  const new(this._api);

  final CajuiApi _api;

  /// Diz ao servidor que este app sabe desenhar fichas e cartões (RN-1200).
  /// Vai junto o modo da Juju (RN-1209). O servidor de antes ignora os dois.
  static Map<String, String> _headers(JujuMode mode) => {
    AnswerPiece.header: '1',
    JujuMode.header: mode.wire,
  };

  @override
  Future<AssistantReply> ask(
    String message, {
    MonthFigures? month,
    bool voice = false,
    void Function(String piece)? onPiece,
    void Function()? onReset,
    String? requestId,
    String? proposalId,
    Future<void>? cancel,
    JujuMode mode = JujuMode.standard,
  }) async {
    final body = {
      'message': message,
      'month': ?month?.toJson(),
      if (voice) 'voice': true,
    };
    Future<AssistantReply> send(Map<String, Object?> body) => onPiece == null
        ? _whole(body, mode)
        : _streamed(body, mode, onPiece, onReset, cancel);

    final reply = await send({
      ...body,
      'requestId': ?requestId,
      'proposalId': ?proposalId,
    });
    if (requestId == null || !_isUnknownField(reply)) return reply;
    // Servidor de antes: recusa o campo que não conhece, e recusa antes de
    // fazer qualquer coisa. Mandar de novo sem ele não lança duas vezes.
    return await send(body);
  }

  static bool _isUnknownField(AssistantReply reply) =>
      reply is AssistantFailed && reply.code == ErrorCode.req01;

  @override
  Future<AssistantReply> fill(
    String proposalId,
    Map<String, Object> values,
  ) async => _read(
    await _api.authenticated(
      (token) => _api.post('/v1/assistant/fill', {
        'proposalId': proposalId,
        'values': values,
      }, token: token),
    ),
  );

  @override
  Future<List<AssistantActionDone>> stop(String requestId) async {
    final outcome = await _api.authenticated(
      (token) => _api.post('/v1/assistant/stop', {
        'requestId': requestId,
      }, token: token),
    );
    return _actions(outcome.body);
  }

  /// A resposta inteira de uma vez, o caminho de sempre.
  Future<AssistantReply> _whole(
    Map<String, Object?> body,
    JujuMode mode,
  ) async {
    final outcome = await _api.authenticated(
      // A conversa pode levar várias chamadas à IA, e o servidor tem um
      // prazo de 45 s para ela inteira: o app espera mais que isso, para a
      // resposta chegar mesmo quando demora. Com os 20 s de um pedido
      // comum, o app dizia "não respondeu" enquanto o servidor ainda
      // lançava — e a pessoa pedia de novo (27/11/2026).
      (token) => _api.post(
        '/v1/assistant/ask',
        body,
        token: token,
        headers: _headers(mode),
        waitFor: CajuiApi.readingTimeout,
      ),
    );
    return _read(outcome);
  }

  AssistantReply _read(ApiOutcome outcome) {
    if (outcome.body case final answer?) return _answer(answer);
    // O tempo de espera vem do servidor, que é quem sabe quanto falta do
    // limite. Antes ele se perdia aqui, e a tela chutava 60 segundos.
    final failure = outcome.failure;
    return AssistantFailed(
      failure?.code ?? ErrorCode.app01,
      retryAfterSeconds: failure?.retryAfterSeconds,
    );
  }

  /// A resposta aos pedaços (BL-138): linhas `piece` vão para [onPiece], e
  /// a última linha é a resposta inteira (`answer`) ou o erro (`error`).
  Future<AssistantReply> _streamed(
    Map<String, Object?> body,
    JujuMode mode,
    void Function(String piece) onPiece,
    void Function()? onReset,
    Future<void>? cancel,
  ) async {
    final outcome = await _api.authenticated(
      (token) => _api.postLines(
        '/v1/assistant/ask',
        {...body, 'stream': true},
        token: token,
        headers: _headers(mode),
        waitFor: CajuiApi.readingTimeout,
        cancel: cancel,
        onLine: (line) {
          if (line['piece'] case final String piece) onPiece(piece);
          if (line['reset'] == true) onReset?.call();
        },
      ),
    );
    return _lastLine(outcome);
  }

  /// A última linha: a resposta inteira, ou por que ela não veio.
  AssistantReply _lastLine(ApiOutcome outcome) {
    final last = outcome.body;
    if (last?['answer'] case final Map<String, Object?> answer) {
      return _answer(answer);
    }
    final failure = last != null && last.containsKey('error')
        ? ApiError.fromJson(last)
        : outcome.failure;
    return AssistantFailed(
      failure?.code ?? ErrorCode.net01,
      retryAfterSeconds: failure?.retryAfterSeconds,
    );
  }

  AssistantReply _answer(Map<String, Object?> json) => AssistantAnswered(
    json['text']! as String,
    isFallback: json['fallback'] as bool? ?? false,
    actions: _actions(json),
    proposals: AssistantProposal.readAll(json),
    batchId: json['lote'] as String?,
    engine: JujuEngine.parse(json['modelo']),
    pieces: [
      if (json['pecas'] case final List<Object?> pieces)
        for (final piece in pieces) ?AnswerPiece.read(piece),
    ],
  );

  static List<AssistantActionDone> _actions(Map<String, Object?>? json) => [
    for (final action in (json?['actions'] as List?) ?? const [])
      if (action is Map)
        AssistantActionDone.fromJson(action.cast<String, Object?>()),
  ];
}
