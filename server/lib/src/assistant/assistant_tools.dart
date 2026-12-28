import 'package:domain/domain.dart';
import 'package:persistence/persistence.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/app/app_tool_catalog.dart';
import 'package:server/src/assistant/app/app_tools.dart';
import 'package:server/src/assistant/assistant_actions.dart';
import 'package:server/src/assistant/assistant_tool_catalog.dart';
import 'package:server/src/assistant/balance_actions.dart';
import 'package:server/src/assistant/coach_book.dart';
import 'package:server/src/assistant/coach_queries.dart';
import 'package:server/src/assistant/coach_tool_catalog.dart';
import 'package:server/src/assistant/debt_paydown.dart';
import 'package:server/src/assistant/due_bills_listing.dart';
import 'package:server/src/assistant/entry_listing.dart';
import 'package:server/src/assistant/entry_revisions.dart';
import 'package:server/src/assistant/income_undo.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/registry/registry_tool_catalog.dart';
import 'package:server/src/assistant/registry/registry_tools.dart';
import 'package:server/src/assistant/settlement_undo.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// Quem atende os pedidos de ferramenta do modelo (ADR-021).
///
/// Recebe o pedido como veio, confere cada argumento, roda a consulta ou a
/// ação e devolve o resultado em texto — nunca uma exceção: o que a
/// ferramenta recusa volta ao modelo como motivo, e ele corrige o pedido ou
/// explica à pessoa.
final class AssistantTools {
  /// Cria as ferramentas sobre o estado [state], o registro [store] e o
  /// relógio [clock]. Com [readOnly] — a sessão da web que entrou com o
  /// código —, só a consulta.
  new({
    required this.state,
    required this.store,
    required this.clock,
    this.readOnly = false,
    this.draws = false,
    this.isVoice = false,
    this.hasModes = false,
  }) : _actions = AssistantActions(state: state, store: store, clock: clock);

  late final DebtPaydown _paydown = DebtPaydown(
    state: state,
    store: store,
    clock: clock,
    actions: _actions,
  );

  /// A projeção do livro.
  final LedgerState state;

  /// O registro de eventos.
  final EventStore store;

  /// De onde vem o dia de hoje.
  final Clock clock;

  /// Se a sessão só lê (RN-906). A conversa passa, as ferramentas que gravam
  /// não: sem isso, a sessão de trinta dias do código lançaria e cancelaria
  /// pela Juju o que a rota de lançamentos recusa.
  final bool readOnly;

  /// Se o app sabe desenhar as peças da resposta (RN-1200). Sem isso, as
  /// ferramentas do app nem são oferecidas: a Juju diria que abriu uma tela
  /// que o app de ontem não abre.
  final bool draws;

  /// Se a pessoa está na conversa por voz.
  final bool isVoice;

  /// Se o app sabe trocar o modo da Juju (RN-1209).
  final bool hasModes;

  final AssistantActions _actions;

  late final EntryRevisions _revisions = EntryRevisions(
    state: state,
    store: store,
    clock: clock,
  );

  late final IncomeUndo _incomes = IncomeUndo(
    state: state,
    store: store,
    clock: clock,
  );

  late final MoneyFactWriter _writer = MoneyFactWriter(
    state: state,
    store: store,
    clock: clock,
  );

  late final BalanceActions _balance = BalanceActions(
    writer: _writer,
    entries: _actions,
  );

  late final RegistryTools _registry = RegistryTools(_writer, hasForms: draws);

  late final AppTools _app = AppTools(
    state: state,
    clock: clock,
    isVoice: isVoice,
    hasModes: hasModes,
  );

  late final SettlementUndo _settlements = SettlementUndo(_writer);

  late final CoachBook _coach = CoachBook(_writer);

  late final CoachQueries _queries = CoachQueries(state: state, clock: clock);

  static const List<ChatTool> _all = [
    ...AssistantToolCatalog.tools,
    ...CoachToolCatalog.tools,
    ...RegistryToolCatalog.tools,
  ];

  static const Set<String> _reading = {
    ...AssistantToolCatalog.readOnly,
    ...CoachToolCatalog.readOnly,
  };

  /// As ferramentas que vão para o modelo: na sessão só de leitura, só a
  /// consulta — o que não é oferecido o modelo nem tenta.
  List<ChatTool> get offered => readOnly
      ? [
          for (final tool in _all)
            if (_reading.contains(tool.name)) tool,
        ]
      : [..._all, if (draws) ...AppToolCatalog.toolsWith(modes: hasModes)];

  /// Atende [call]. Na sessão só de leitura, o que grava é recusado aqui
  /// também, para o caso de o modelo pedir o que não lhe foi oferecido.
  /// [known] são os valores que já apareceram na conversa: `calcular` só
  /// aceita esses.
  Future<ToolOutcome> run(ToolCall call, {Set<int> known = const {}}) async {
    if (readOnly && !_reading.contains(call.name)) {
      return ToolOutcome.failed(readOnlyRefusal);
    }
    try {
      return await (_follow(call, known) ??
          _registry.run(call) ??
          (draws ? _app.run(call) : null) ??
          _dispatch(call));
    } on ToolRefusal catch (refusal) {
      return ToolOutcome.failed(refusal.message);
    }
  }

  /// O motivo, nas palavras que o modelo lê, de não gravar nada na consulta.
  static const readOnlyRefusal =
      'esta conversa vem da consulta pela web, que só lê: lançar, cancelar, '
      'registrar renda, mudar categoria, abater dívida, marcar conta paga e '
      'mexer em metas ou no cadastro se fazem no celular';

  /// As ferramentas de acompanhamento; nulo quando o pedido é das outras.
  Future<ToolOutcome>? _follow(ToolCall call, Set<int> known) {
    final args = call.arguments;
    return switch (call.name) {
      CoachToolCatalog.informBalance => _balance.inform(args),
      CoachToolCatalog.payBill => _balance.pay(args),
      CoachToolCatalog.report => _answered(() => _queries.report(args)),
      CoachToolCatalog.canBuy => _answered(() => _queries.canBuy(args)),
      CoachToolCatalog.calculate => _answered(
        () => _queries.calculate(args, known),
      ),
      CoachToolCatalog.defineGoal => _coach.defineGoal(args),
      CoachToolCatalog.saveForGoal => _coach.saveForGoal(args),
      CoachToolCatalog.note => _coach.note(args),
      CoachToolCatalog.closeNote => _coach.closeNote(args),
      _ => null,
    };
  }

  static Future<ToolOutcome> _answered(
    Map<String, Object?> Function() query,
  ) async => ToolOutcome.done(query());

  Future<ToolOutcome> _dispatch(ToolCall call) => switch (call.name) {
    AssistantToolCatalog.recordExpense => _actions.record(call.arguments),
    AssistantToolCatalog.cancelEntry => _cancel(call.arguments),
    AssistantToolCatalog.recordIncome => _actions.income(call.arguments),
    AssistantToolCatalog.recategorize => _revisions.recategorize(
      call.arguments,
    ),
    AssistantToolCatalog.correctEntry => _revisions.correct(call.arguments),
    AssistantToolCatalog.payDownDebt => _paydown.pay(call.arguments),
    AssistantToolCatalog.listEntries => _list(call.arguments),
    AssistantToolCatalog.dueBills => Future.value(
      ToolOutcome.done({'contas': DueBillsListing.of(state, clock.today())}),
    ),
    _ => Future.value(
      ToolOutcome.failed('ferramenta desconhecida: ${call.name}'),
    ),
  };

  /// O mesmo pedido cancela despesa, desfaz recebimento ou desfaz pagamento
  /// de fatura: a pessoa diz "tira isso", e o id diz o que é.
  Future<ToolOutcome> _cancel(Map<String, Object?> args) {
    final id = args['id'];
    if (id is String && _incomes.owns(id)) return _incomes.cancel(id);
    if (id is String && _settlements.owns(id)) return _settlements.cancel(id);
    return _actions.cancel(args);
  }

  Future<ToolOutcome> _list(Map<String, Object?> args) async {
    final month = ToolArgs.month(args, 'mes') ?? clock.today().budgetMonth;
    return ToolOutcome.done(EntryListing.of(state, month: month));
  }
}
