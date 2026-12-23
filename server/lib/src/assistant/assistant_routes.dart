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
import 'package:server/src/assistant/coach_context.dart';
import 'package:server/src/assistant/due_bills_listing.dart';
import 'package:server/src/assistant/payment_choice.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/sheet_numbers.dart';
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

  /// O que a IA pode citar nas ferramentas: as categorias e os cartões
  /// pelos identificadores, e as formas de pagamento fixas.
  Map<String, Object?> get _catalog => {
    'categorias': [
      for (final category in state.categories.values)
        {
          'id': category.id,
          'nome': category.name,
          'bloco': category.block.name,
        },
    ],
    'cartoes': [
      for (final card in state.cards.values) {'id': card.id, 'nome': card.name},
    ],
    // Os salários da planilha, para "recebi o salário da Bia" cair no da
    // Bia (registrar_renda com salario_id).
    'salarios': [
      for (final salary in ServerFinances.of(state).plan.salaries)
        {
          'id': salary.id,
          'nome': salary.name,
          'esperado_centavos': salary.expectedAmount.cents,
          'dia': salary.expectedDay,
        },
    ],
    'dividas': _debts,
    'formas_de_pagamento': PaymentChoice.options,
    ...CoachContext.tracked(
      ServerFinances.of(state),
      clock.today(),
      householdNames: HouseholdFacts.namesIn(state),
    ),
  };

  /// As dívidas que a Juju pode abater (`abater_divida`), com o que ainda se
  /// deve hoje. Parcela no cartão fica de fora: ela se paga pela fatura.
  List<Map<String, Object?>> get _debts {
    final today = clock.today();
    return [
      for (final debt in ServerFinances.of(state).debts)
        if (debt.kind != DebtKind.cardInstallment)
          {
            'id': debt.id,
            'credor': debt.creditor,
            'ainda_deve_centavos': DebtCalendar.outstandingOn(
              debt,
              today,
            ).cents,
          },
    ];
  }

  /// O aviso que vai no cadastro quando a conversa vem da consulta pela web
  /// (RN-906). As instruções fixas não mudam — são o começo que a IA guarda
  /// em cache (RN-916) —, e sem o aviso a Juju diria que lançou o que não
  /// pôde lançar.
  static const _consultOnly =
      'esta conversa vem da consulta pela web, que só lê. Você não lança, '
      'não cancela, não registra renda e não muda categoria daqui; se a '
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
      'app. O detalhe ela lê na tela.';

  /// O roteador, montado em `/v1/assistant`.
  Router get router => Router()
    ..post('/ask', _ask)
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
  ) {
    final session = Authenticate.sessionOf(request);
    final readOnly = session.scope == SessionScope.webReadOnly;
    return assistant.ask(
      sessionId: session.deviceId,
      message: question.message,
      context: _contextWith(question.month),
      catalog: {
        ..._catalog,
        ...DueBillsListing.inContext(state, clock.today()),
        ...CoachContext.now(
          ServerFinances.of(state),
          clock.today(),
          householdNames: HouseholdFacts.namesIn(state),
        ),
        if (readOnly) 'acesso': _consultOnly,
        if (question.voice) 'modo': _voiceMode,
      },
      tools: _tools(readOnly: readOnly),
      householdNames: HouseholdFacts.namesIn(state),
      onPiece: wires.onPiece,
      onReset: wires.onReset,
      quick: question.voice,
      cancellation: wires.cancellation,
      trace: wires.trace,
    );
  }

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

  /// A pergunta deste aparelho; `null` do app que ainda não manda o
  /// identificador.
  static String? _keyOf(Request request, String? requestId) => requestId == null
      ? null
      : '${Authenticate.sessionOf(request).deviceId}/$requestId';

  /// A pergunta, os números do mês que a tela mostra, já conferidos, se
  /// ela veio da conversa por voz, se a resposta vai aos pedaços (BL-138) e
  /// o identificador que junta as repetições.
  static _Question _questionOf(Object? raw) {
    final body = JsonReader(
      raw,
      allowed: const {'message', 'month', 'voice', 'stream', 'requestId'},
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

  AssistantTools _tools({required bool readOnly}) => AssistantTools(
    state: state,
    store: store,
    clock: clock,
    readOnly: readOnly,
  );
}

typedef _Question = ({
  String message,
  MonthFigures? month,
  bool voice,
  bool stream,
  String? requestId,
});

/// O que liga uma pergunta a quem a fez: por onde saem as frases, como ela
/// é interrompida e onde ficam as medidas.
typedef _Wires = ({
  void Function(String)? onPiece,
  void Function()? onReset,
  AskCancellation cancellation,
  AskTrace trace,
});
