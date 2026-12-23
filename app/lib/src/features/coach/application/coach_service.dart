import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os casos de uso do acompanhamento: metas e anotações (RN-1140 a
/// RN-1150). São os mesmos fatos que a Juju grava pela conversa.
class CoachService {
  /// Cria os casos de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem o livro, o relógio e o gerador de identificador.
  final Ref ref;

  LedgerController get _ledger => ref.read(ledgerProvider.notifier);

  /// Cria uma meta, ou guarda a versão nova de [known].
  Future<void> defineGoal({
    required String name,
    required Money target,
    BudgetMonth? byMonth,
    SavingsGoal? known,
    bool isClosed = false,
  }) => _ledger.append(
    MoneyFactKept(
      GoalDefined(
        SavingsGoal(
          id: known?.id ?? 'goal-${ref.read(newIdProvider)()}',
          name: name,
          target: target,
          byMonth: byMonth,
          isClosed: isClosed,
          definedAt: _stampAfter(known?.definedAt),
        ),
      ),
    ),
  );

  /// Guarda [amount] em [goal]; o valor sai do saldo (RN-1141).
  Future<void> save(SavingsGoal goal, Money amount) => _move(goal.id, amount);

  /// Tira [amount] de [goal] de volta para o saldo. Devolve `false`, sem
  /// gravar, quando a meta não tem tudo isso.
  Future<bool> takeOut(SavingsGoal goal, Money amount) async {
    final kept = await _ledger.appendFrom((book) {
      final money = BookFinances.of(book).money;
      if (amount > GoalProgress.of(goal, money.deposits).saved) return null;
      return _deposit(goal.id, -amount);
    });
    return kept != null;
  }

  /// Desfaz o depósito [id], que a Juju fez na conversa: um movimento
  /// contrário, com o identificador dele, para o segundo toque não devolver
  /// duas vezes.
  Future<bool> undoDeposit(String id) async {
    final kept = await _ledger.appendFrom((book) {
      final deposit = _depositOf(book, id);
      return deposit == null
          ? null
          : _deposit(deposit.goalId, -deposit.amount, id: 'undo-$id');
    });
    return kept != null;
  }

  /// Encerra a anotação [id]: o combinado cumprido ou não, ou a lembrança
  /// que a pessoa apagou.
  Future<bool> closeNote(String id, {bool? kept}) async {
    final closed = await _ledger.appendFrom((book) {
      final note = BookFinances.of(book).money.openNotes
          .where((each) => each.id == id)
          .firstOrNull;
      return note == null
          ? null
          : MoneyFactKept(
              CoachNoted(note.closed(_stampAfter(note.definedAt), kept: kept)),
            );
    });
    return closed != null;
  }

  Future<void> _move(String goalId, Money amount) =>
      _ledger.append(_deposit(goalId, amount));

  MoneyFactKept _deposit(String goalId, Money amount, {String? id}) =>
      MoneyFactKept(
        GoalMoved(
          GoalDeposit(
            id: id ?? 'saved-${ref.read(newIdProvider)()}',
            goalId: goalId,
            amount: amount,
            on: ref.read(clockProvider).today(),
          ),
        ),
      );

  static GoalDeposit? _depositOf(LedgerBook book, String id) =>
      BookFinances.of(book).money.deposits
          .where((each) => each.id == id)
          .firstOrNull;

  /// Agora, ou logo depois de [known] quando o relógio daqui está atrás
  /// (ADR-024).
  DateTime _stampAfter(DateTime? known) {
    final now = ref.read(clockProvider).now();
    return known == null || now.isAfter(known)
        ? now
        : known.add(const Duration(milliseconds: 1));
  }
}

/// Os casos de uso do acompanhamento.
final coachServiceProvider = Provider<CoachService>(CoachService.new);
