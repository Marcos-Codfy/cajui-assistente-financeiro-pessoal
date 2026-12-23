import 'package:domain/domain.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/money_fact_writer.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/assistant/tool_args.dart';
import 'package:server/src/assistant/tool_outcome.dart';
import 'package:server/src/assistant/tool_refusal.dart';

/// O que a Juju acompanha com a pessoa: metas, combinados e lembranças
/// (RN-1140 a RN-1150). Só entra o que a pessoa disse ou aceitou.
final class CoachBook {
  /// Cria o caderno, que grava por [writer].
  const new(this.writer);

  /// Quem grava os fatos.
  final MoneyFactWriter writer;

  MoneyFacts get _money => ServerFinances.of(writer.state).money;

  /// Cria a meta de [args], ou muda a que tem o `meta_id` dado.
  Future<ToolOutcome> defineGoal(Map<String, Object?> args) async {
    final id = ToolArgs.text(args, 'meta_id');
    final known = id == null ? null : _goalOf(id);
    final goal = SavingsGoal(
      id: known?.id ?? writer.newId('meta'),
      name: _goalName(args, known),
      target: known != null && args['valor_centavos'] == null
          ? known.target
          : Money.fromCents(ToolArgs.positiveCents(args, 'valor_centavos')),
      byMonth: _deadline(args) ?? known?.byMonth,
      isClosed: ToolArgs.flag(args, 'encerrar'),
      definedAt: writer.stampAfter(known?.definedAt),
    );
    await writer.keep(GoalDefined(goal));
    return ToolOutcome.done(
      {'ok': true, 'encerrada': goal.isClosed, ..._progress(goal)},
      action: AssistantAction.told(
        kind: 'goal',
        id: goal.id,
        label: 'Meta ${goal.name}',
        amountCents: goal.target.cents,
      ),
    );
  }

  /// Guarda dinheiro na meta de [args], ou tira, com `tirar` (RN-1141).
  Future<ToolOutcome> saveForGoal(Map<String, Object?> args) async {
    final goal = _goalOf(ToolArgs.required(args, 'meta_id'));
    final amount = Money.fromCents(
      ToolArgs.positiveCents(args, 'valor_centavos'),
    );
    final takesOut = ToolArgs.flag(args, 'tirar');
    final saved = GoalProgress.of(goal, _money.deposits).saved;
    if (takesOut && amount > saved) {
      throw ToolRefusal(
        'só há ${MoneyFormat.brl(saved)} guardados nessa meta; nada foi '
        'gravado',
      );
    }
    final deposit = GoalDeposit(
      id: writer.newId('guardado'),
      goalId: goal.id,
      amount: takesOut ? -amount : amount,
      on: writer.clock.today(),
    );
    await writer.keep(GoalMoved(deposit));
    return ToolOutcome.done(
      {'ok': true, ..._progress(goal)},
      action: AssistantAction.told(
        kind: 'saved',
        id: deposit.id,
        label: takesOut ? 'Tirado de ${goal.name}' : 'Guardado: ${goal.name}',
        amountCents: amount.cents,
      ),
    );
  }

  /// Anota o combinado ou a lembrança de [args].
  Future<ToolOutcome> note(Map<String, Object?> args) async {
    if (_money.openNotes.length >= CoachNote.maxOpen) {
      throw const ToolRefusal(
        'já há 30 anotações abertas; encerre alguma antes',
      );
    }
    final isAgreement = ToolArgs.text(args, 'tipo') == 'combinado';
    final today = writer.clock.today();
    final text = ToolArgs.required(args, 'texto');
    final repeated = _money.openNotes.any(
      (note) => note.text.toLowerCase() == text.toLowerCase(),
    );
    if (repeated) {
      return const ToolOutcome.done({'ok': true, 'ja_existia': true});
    }
    final note = CoachNote(
      id: writer.newId('nota'),
      kind: isAgreement ? CoachNoteKind.agreement : CoachNoteKind.memory,
      text: text,
      reviewOn: isAgreement
          ? ToolArgs.date(args, 'conferir_em') ?? today.addDays(7)
          : null,
      definedAt: writer.stampAfter(null),
    );
    await writer.keep(CoachNoted(note));
    return _noted(note);
  }

  /// Encerra a anotação de [args]: o combinado cumprido ou não, ou a
  /// lembrança que não vale mais.
  Future<ToolOutcome> closeNote(Map<String, Object?> args) async {
    final id = ToolArgs.required(args, 'id');
    final note = _money.openNotes.where((each) => each.id == id).firstOrNull;
    if (note == null) {
      throw const ToolRefusal('não há anotação aberta com esse id');
    }
    final closed = note.closed(
      writer.stampAfter(note.definedAt),
      kept: args.containsKey('cumprido')
          ? ToolArgs.flag(args, 'cumprido')
          : null,
    );
    await writer.keep(CoachNoted(closed));
    return ToolOutcome.done(
      {'ok': true, 'encerrada': note.text},
      action: AssistantAction.told(
        kind: 'noteClosed',
        id: note.id,
        label: note.text,
        amountCents: 0,
      ),
    );
  }

  static ToolOutcome _noted(CoachNote note) => ToolOutcome.done(
    {'ok': true, 'id': note.id, 'texto': note.text, 'conferir_em': ?_on(note)},
    action: AssistantAction.told(
      kind: 'note',
      id: note.id,
      label: note.text,
      amountCents: 0,
    ),
  );

  static String? _on(CoachNote note) => note.reviewOn?.toString();

  SavingsGoal _goalOf(String id) =>
      _money.goals
          .where((goal) => goal.id == id && !goal.isClosed)
          .firstOrNull ??
      (throw const ToolRefusal('meta não encontrada: use um id de "metas"'));

  static String _goalName(Map<String, Object?> args, SavingsGoal? known) =>
      ToolArgs.text(args, 'nome', maxLength: SavingsGoal.maxName) ??
      known?.name ??
      (throw const ToolRefusal('falta o nome da meta ("nome")'));

  BudgetMonth? _deadline(Map<String, Object?> args) {
    final by = ToolArgs.month(args, 'ate_mes');
    final current = writer.clock.today().budgetMonth;
    if (by == null || !by.isBefore(current)) return by;
    // "Até março", dito em dezembro, é o março que vem: o modelo às vezes
    // manda o que já passou.
    final next = by.addMonths(12);
    if (next.isBefore(current)) {
      throw const ToolRefusal('o prazo da meta já passou');
    }
    return next;
  }

  Map<String, Object?> _progress(SavingsGoal goal) {
    final progress = GoalProgress.of(goal, _money.deposits);
    final monthly = progress.perMonth(writer.clock.today().budgetMonth);
    return {
      'meta': goal.name,
      'meta_id': goal.id,
      'guardado': MoneyFormat.brl(progress.saved),
      'falta': MoneyFormat.brl(progress.missing),
      if (monthly != null) 'guardar_por_mes': MoneyFormat.brl(monthly),
    };
  }
}
