import 'package:api_contract/api_contract.dart';
import 'package:domain/domain.dart';
import 'package:persistence/persistence.dart';
import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/ask_registry.dart';
import 'package:server/src/assistant/ask_trace.dart';
import 'package:server/src/assistant/assistant_context.dart';
import 'package:server/src/assistant/assistant_prompt.dart';
import 'package:server/src/assistant/assistant_service.dart';
import 'package:server/src/assistant/assistant_stream.dart';
import 'package:server/src/assistant/assistant_tools.dart';
import 'package:server/src/assistant/context/assistant_catalog.dart';
import 'package:server/src/assistant/proposal/form_route.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/sheet_numbers.dart';
import 'package:server/src/assistant/undone_since.dart';
import 'package:server/src/auth/authenticate.dart';
import 'package:server/src/auth/session_scope.dart';
import 'package:server/src/http/error_response.dart';
import 'package:server/src/http/request_body.dart';
import 'package:server/src/ledger/household_facts.dart';
import 'package:server/src/ledger/ledger_state.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

/// A rota da conversa com o assistente.
///
/// Recebe **só a pergunta**. O resumo do mês e o cadastro são montados aqui,
/// no servidor, a partir do estado (RN-915); as ferramentas que a IA pede
/// escrevem no mesmo registro das rotas, pelo mesmo caminho (ADR-021).
final class AssistantRoutes {
  /// Cria as rotas. Sem [service] — servidor sem a credencial da IA —, toda
  /// pergunta recebe `E-AI-01`, e o resto do app segue funcionando.
  new({
    required this.state,
    required this.store,
    required this.clock,
    this.service,
    this.log,
    AskRegistry? asks,
  }) : asks = asks ?? AskRegistry();

  /// O estado dos lançamentos.
  final LedgerState state;

  /// O registro de eventos, por onde as ferramentas gravam.
  final EventStore store;

  /// De onde vem o dia de hoje.
  final Clock clock;

  /// Quem fala com a IA.
  final AssistantService? service;

  /// Para onde vai a linha de medidas de cada pergunta.
  final void Function(String line)? log;

  /// As perguntas de agora há pouco, para a repetida não rodar duas vezes.
  final AskRegistry asks;

  /// O contexto do mês de hoje, montado a cada pergunta: um lançamento feito
  /// um minuto atrás já conta na resposta. Os números do mês são os que o
  /// celular mandou, quando mandou — os da tela dele, mesmo com algo ainda
  /// por sincronizar; sem eles, os que o servidor tem.
  AssistantContext _contextWith(MonthFigures? month) => AssistantContext.build(
    today: clock.today(),
    entries: state.entries,
    categories: state.categories,
    reversals: state.reversals.values,
    sheet: month == null
        ? SheetNumbers.of(ServerFinances.of(state), clock.today())
        : SheetNumbers.from(month, clock.today()),
    received: state.receivedIn(clock.today().budgetMonth),
  );

  /// O cadastro que acompanha a pergunta, reaproveitado enquanto o livro não
  /// muda.
  late final _catalog = AssistantCatalog(state: state, clock: clock);

  /// O aviso que vai no cadastro quando a conversa vem da consulta pela web
  /// (RN-906). As instruções fixas não mudam — são o começo que a IA guarda
  /// em cache (RN-916) —, e sem o aviso a Juju diria que lançou o que não
  /// pôde lançar.
  static const _consultOnly =
      'esta conversa vem da consulta pela web, que só lê. Você não lança, '
      'não cancela, não registra renda, não muda categoria e não mexe no '
      'cadastro daqui; se a '
      'pessoa pedir, diga numa frase que isso se faz no celular.';

  /// O aviso que vai no cadastro quando a pergunta vem da conversa por
  /// voz (BL-139, 07/12/2026): a resposta é ouvida, e ouvir cansa mais que
  /// ler. Vai no cadastro, e não nas instruções fixas, pelo mesmo motivo do
  /// aviso da consulta: o começo das instruções fica em cache (RN-916).
  static const _voiceMode =
      'a pessoa está conversando por voz e vai ouvir a resposta. Responda em '
      'uma ou duas frases curtas, como quem fala: sem lista, sem tabela e só '
      'com os valores que respondem a pergunta. Escreva os valores como '
      r'sempre, em R$ 0,00, e nunca por extenso: quem lê em voz alta é o '
      'app. O detalhe ela lê na tela. Quando o resultado de uma ferramenta '
      'trouxer "ja_falado", ela já ouviu essa confirmação: não a repita. Se '
      'ela perguntou mais alguma coisa, responda; se não, diga em uma frase '
      'curta algo útil sobre isso, ou só "ok".';

  /// O roteador, montado em `/v1/assistant`.
  Router get router => Router()
    ..post('/ask', _ask)
    ..post('/fill', FormRoute(service?.proposals).call)
    ..post('/stop', _stop);

  Future<Response> _ask(Request request) => RequestBody.handle(
    request,
    _questionOf,
    (question) async {
      final assistant = service;
      if (assistant == null) return Responses.error(request, ErrorCode.ai01);
      final cancellation = AskCancellation();
      final trace = AskTrace(voice: question.voice, stream: question.stream);
      Future<AssistantOutcome> run([
        void Function(String)? onPiece,
        void Function()? onReset,
      ]) async {
        final outcome = await asks.run(
          _keyOf(request, question.requestId),
          cancellation,
          () => _answer(request, question, assistant, (
            onPiece: onPiece,
            onReset: onReset,
            cancellation: cancellation,
            trace: trace,
          )),
        );
        log?.call(trace.line(Responses.refOf(request), outcome));
        return outcome;
      }

      if (!question.stream) return _reply(request, await run());
      return AssistantStream.respond(request, run, onGone: cancellation.cancel);
    },
  );

  Future<AssistantOutcome> _answer(
    Request request,
    _Question question,
    AssistantService assistant,
    _Wires wires,
  ) async {
    final session = Authenticate.sessionOf(request);
    final readOnly = session.scope == SessionScope.webReadOnly;
    final id = readOnly ? null : session.deviceId;
    final settled = await _settle(id, question, assistant, wires);
    return settled ??
        await assistant.ask(
          sessionId: session.deviceId,
          message: question.message,
          context: _contextWith(question.month),
          catalog: _catalogFor(id, question, assistant),
          tools: _tools(
            readOnly: readOnly,
            draws: !readOnly && request.headers[AnswerPiece.header] != null,
            isVoice: question.voice,
          ),
          householdNames: HouseholdFacts.namesIn(state),
          onPiece: wires.onPiece,
          onReset: wires.onReset,
          quick: question.voice,
          cancellation: wires.cancellation,
          trace: wires.trace,
          changes: UndoneSince(state)
              .told(assistant.window.of(session.deviceId)),
        );
  }

  /// O cadastro e o que é só desta pergunta. Sem [sessionId] é a consulta pela
  /// web.
  Map<String, Object?> _catalogFor(
    String? sessionId,
    _Question question,
    AssistantService assistant,
  ) => {
    ..._catalog.now,
    ...assistant.proposals.contextOf(sessionId),
    if (sessionId == null) 'acesso': _consultOnly,
    if (question.voice) 'modo': _voiceMode,
  };

  /// O sim ou o não a uma proposta. Sem [sessionId] é a sessão da web, que só
  /// consulta: não há proposta que ela possa confirmar.
  static Future<AssistantOutcome?> _settle(
    String? sessionId,
    _Question question,
    AssistantService assistant,
    _Wires wires,
  ) async => sessionId == null
      ? null
      : await assistant.settle(
          sessionId: sessionId,
          message: question.message,
          proposalId: question.proposalId,
          onPiece: wires.onPiece,
        );

  /// Para a pergunta `requestId` deste aparelho e devolve o que ela já
  /// tinha gravado, para o app oferecer o Desfazer.
  Future<Response> _stop(Request request) => RequestBody.handle(
    request,
    (raw) => JsonReader(
      raw,
      allowed: const {'requestId'},
    ).string('requestId', maxLength: _maxRequestId),
    (requestId) async {
      final actions = await asks.stop(_keyOf(request, requestId)!);
      return Responses.json({
        'actions': [for (final action in actions) action.toJson()],
      });
    },
  );

  static const _maxRequestId = 64;

  /// O "Guardar tudo" cita todas as propostas do conjunto.
  static const _maxBatchId = 1000;

  /// A pergunta deste aparelho; `null` do app que ainda não manda o
  /// identificador.
  static String? _keyOf(Request request, String? requestId) => requestId == null
      ? null
      : '${Authenticate.sessionOf(request).deviceId}/$requestId';

  /// A pergunta, os números do mês que a tela mostra, já conferidos, se
  /// ela veio da conversa por voz, se a resposta vai aos pedaços (BL-138) e
  /// o identificador que junta as repetições. O `proposalId` vem do botão de
  /// confirmar, e diz a qual proposta a pessoa respondeu (RN-1171).
  static _Question _questionOf(Object? raw) {
    final body = JsonReader(
      raw,
      allowed: const {
        'message', 'month', 'voice', 'stream', 'requestId', 'proposalId', //
      },
    );
    return (
      message: body.string(
        'message',
        maxLength: AssistantPrompt.maxMessageLength,
      ),
      month: MonthFigures.fromJson(raw is Map ? raw['month'] : null),
      voice: body.boolean('voice', orElse: false),
      stream: body.boolean('stream', orElse: false),
      requestId: body.optionalString('requestId', maxLength: _maxRequestId),
      proposalId: body.optionalString('proposalId', maxLength: _maxBatchId),
    );
  }

  static Response _reply(Request request, AssistantOutcome outcome) {
    final (answer, error) = (outcome.answer, outcome.error);
    if (answer == null || error != null) {
      return Responses.error(
        request,
        error ?? ErrorCode.ai01,
        retryAfterSeconds: outcome.retryAfterSeconds,
      );
    }
    return Responses.json(answer.toJson());
  }

  AssistantTools _tools({
    required bool readOnly,
    required bool draws,
    required bool isVoice,
  }) => AssistantTools(
    state: state,
    store: store,
    clock: clock,
    readOnly: readOnly,
    draws: draws,
    isVoice: isVoice,
  );
}

typedef _Question = ({
  String message,
  MonthFigures? month,
  bool voice,
  bool stream,
  String? requestId,
  String? proposalId,
});

/// O que liga uma pergunta a quem a fez: por onde saem as frases, como ela
/// é interrompida e onde ficam as medidas.
typedef _Wires = ({
  void Function(String)? onPiece,
  void Function()? onReset,
  AskCancellation cancellation,
  AskTrace trace,
});
