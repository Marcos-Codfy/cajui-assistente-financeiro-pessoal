import 'package:domain/src/balance/balance_anchor.dart';
import 'package:domain/src/balance/bill_payment.dart';
import 'package:domain/src/balance/goal_deposit.dart';
import 'package:domain/src/balance/money_fact.dart';
import 'package:domain/src/balance/retired_kind.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/card/settlement.dart';
import 'package:domain/src/coach/coach_note.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/goals/goal_progress.dart';
import 'package:domain/src/goals/savings_goal.dart';
import 'package:domain/src/shared/edit_stamp.dart';
import 'package:meta/meta.dart';

/// O que os fatos do dinheiro dizem agora: o saldo informado, o que foi pago,
/// as metas e as anotações da Juju (RN-1130).
@immutable
final class MoneyFacts {
  /// Cria os fatos.
  const new({
    this.anchor,
    this.cards = const [],
    this.everyCard = const [],
    this.settlements = const [],
    this.billPayments = const [],
    this.debtPayments = const {},
    this.deposits = const [],
    this.goals = const [],
    this.notes = const [],
    this.retiredCardIds = const {},
    this.retiredDebtIds = const {},
  });

  /// Os fatos [facts], em qualquer ordem, com o que o livro já sabe dos
  /// [cards], das faturas pagas ([settlements]) e das parcelas pagas
  /// ([debtPayments]). Dois celulares com os mesmos fatos em ordem
  /// diferente chegam ao mesmo resultado.
  factory of(
    Iterable<MoneyFact> facts, {
    required List<CreditCard> cards,
    required Iterable<Settlement> settlements,
    required Map<String, String> debtPayments,
  }) {
    final retiredCards = _retired(facts, RetiredKind.card);
    return MoneyFacts(
      anchor: BalanceAnchor.newest(
        facts.whereType<BalanceInformed>().map((fact) => fact.anchor),
      ),
      cards: [
        for (final card in cards)
          if (!retiredCards.contains(card.id)) card,
      ],
      everyCard: cards,
      retiredCardIds: retiredCards,
      retiredDebtIds: _retired(facts, RetiredKind.debt),
      settlements: _standing(settlements, facts),
      billPayments: _payments(facts),
      debtPayments: debtPayments,
      deposits: _deposits(facts),
      goals: _goals(facts),
      notes: _notes(facts),
    );
  }

  static List<SavingsGoal> _goals(Iterable<MoneyFact> facts) => _newest(
    facts.whereType<GoalDefined>().map((fact) => fact.goal),
    (goal) => goal.id,
    (goal) => goal.definedAt,
  );

  static List<CoachNote> _notes(Iterable<MoneyFact> facts) => _newest(
    facts.whereType<CoachNoted>().map((fact) => fact.note),
    (note) => note.id,
    (note) => note.definedAt,
  );

  /// As faturas pagas que ninguém desfez.
  static List<Settlement> _standing(
    Iterable<Settlement> settlements,
    Iterable<MoneyFact> facts,
  ) {
    final undone = {
      for (final fact in facts.whereType<SettlementUndone>()) fact.settlementId,
    };
    return [
      for (final settlement in settlements)
        if (!undone.contains(settlement.id)) settlement,
    ];
  }

  /// Os itens do tipo [kind] cuja última palavra foi "apagar".
  static Set<String> _retired(Iterable<MoneyFact> facts, RetiredKind kind) => {
    for (final fact in _newest(
      facts.whereType<ItemRetired>().where((fact) => fact.kind == kind),
      (fact) => fact.itemId,
      (fact) => fact.definedAt,
    ))
      if (!fact.isRestored) fact.itemId,
  };

  static List<BillPayment> _payments(Iterable<MoneyFact> facts) => [
    for (final link in _newest(
      facts.whereType<BillLinked>(),
      (link) => link.payment.entryId,
      (link) => link.definedAt,
    ))
      if (!link.isUndone) link.payment,
  ];

  /// Um depósito por identificador: o mesmo fato pode chegar duas vezes.
  static List<GoalDeposit> _deposits(Iterable<MoneyFact> facts) => [
    ...{
      for (final fact in facts.whereType<GoalMoved>())
        fact.deposit.id: fact.deposit,
    }.values,
  ];

  /// O último saldo que a pessoa informou; nulo se nunca informou.
  final BalanceAnchor? anchor;

  /// Os cartões em uso, de onde saem as faturas.
  final List<CreditCard> cards;

  /// As faturas pagas.
  final List<Settlement> settlements;

  /// As contas pagas.
  final List<BillPayment> billPayments;

  /// As parcelas pagas: do lançamento para a dívida.
  final Map<String, String> debtPayments;

  /// O que foi guardado nas metas.
  final List<GoalDeposit> deposits;

  /// As metas, na versão mais nova de cada uma, inclusive as encerradas.
  final List<SavingsGoal> goals;

  /// As anotações da Juju, na versão mais nova, inclusive as encerradas.
  final List<CoachNote> notes;

  /// Todos os cartões, inclusive os apagados: a fatura paga em outubro
  /// continua com nome e itens.
  final List<CreditCard> everyCard;

  /// Os cartões apagados (RN-350).
  final Set<String> retiredCardIds;

  /// As dívidas apagadas (RN-350).
  final Set<String> retiredDebtIds;

  /// As dívidas de [debts] que continuam no cadastro. A parcela de um cartão
  /// apagado sai com ele, e volta com ele.
  List<Debt> activeDebts(Iterable<Debt> debts) => [
    for (final debt in debts)
      if (!retiredDebtIds.contains(debt.id) &&
          !retiredCardIds.contains(debt.cardId))
        debt,
  ];

  /// O andamento das metas abertas.
  List<GoalProgress> get openGoals => [
    for (final goal in goals)
      if (!goal.isClosed) GoalProgress.of(goal, deposits),
  ];

  /// As anotações abertas.
  List<CoachNote> get openNotes => [
    for (final note in notes)
      if (!note.isClosed) note,
  ];

  /// A versão mais nova de cada item, na ordem em que apareceram.
  static List<T> _newest<T>(
    Iterable<T> versions,
    String Function(T) idOf,
    DateTime Function(T) stampOf,
  ) {
    final newest = <String, T>{};
    for (final version in versions) {
      final current = newest[idOf(version)];
      if (current == null ||
          !EditStamp.isNewer(stampOf(current), stampOf(version))) {
        newest[idOf(version)] = version;
      }
    }
    return [...newest.values];
  }
}
