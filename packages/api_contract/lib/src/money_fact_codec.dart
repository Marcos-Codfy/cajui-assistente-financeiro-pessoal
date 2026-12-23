import 'package:api_contract/src/entry_codec.dart';
import 'package:api_contract/src/json_reader.dart';
import 'package:domain/domain.dart';

/// A ida e a volta dos fatos do saldo real e do acompanhamento.
///
/// O aparelho e o servidor usam este mesmo codec. A leitura recusa o que não
/// fecha, porque o servidor guarda o que recebe (T-05).
abstract final class MoneyFactCodec {
  /// O tipo do fato "saldo informado" (RN-1131).
  static const balanceInformed = 'balance.informed';

  /// O tipo do fato "conta paga" (RN-1133).
  static const billLinked = 'bill.linked';

  /// O tipo do fato "pagamento de fatura desfeito".
  static const settlementUndone = 'settlement.undone';

  /// O tipo do fato "meta definida" (RN-1140).
  static const goalDefined = 'goal.defined';

  /// O tipo do fato "dinheiro guardado" (RN-1141).
  static const goalMoved = 'goal.moved';

  /// O tipo do fato "anotação da Juju" (RN-1150).
  static const coachNoted = 'coach.noted';

  /// Cartão ou dívida que saiu do cadastro, ou voltou.
  static const itemRetired = 'item.retired';

  /// Todos os tipos deste codec.
  static const Set<String> types = {
    balanceInformed,
    billLinked,
    settlementUndone,
    goalDefined,
    goalMoved,
    coachNoted,
    itemRetired,
  };

  /// Os movimentos de um dia só não chegam perto disto.
  static const _maxCovered = 400;

  /// O tipo de [fact].
  static String typeOf(MoneyFact fact) => switch (fact) {
    BalanceInformed() => balanceInformed,
    BillLinked() => billLinked,
    SettlementUndone() => settlementUndone,
    GoalDefined() => goalDefined,
    GoalMoved() => goalMoved,
    CoachNoted() => coachNoted,
    ItemRetired() => itemRetired,
  };

  /// O que gravar para [fact].
  static Map<String, Object?> encode(MoneyFact fact) => switch (fact) {
    BalanceInformed(:final anchor) => _encodeAnchor(anchor),
    BillLinked(:final payment, :final definedAt, :final isUndone) => {
      'billId': payment.billId,
      'month': '${payment.month}',
      'entryId': payment.entryId,
      'own': payment.isOwn,
      'undone': isUndone,
      'definedAt': _at(definedAt),
    },
    SettlementUndone(:final settlementId) => {'settlementId': settlementId},
    GoalDefined(:final goal) => _encodeGoal(goal),
    GoalMoved(:final deposit) => {
      'id': deposit.id,
      'goalId': deposit.goalId,
      'amountCents': deposit.amount.cents,
      'on': '${deposit.on}',
    },
    CoachNoted(:final note) => _encodeNote(note),
    ItemRetired() => {
      'kind': fact.kind.name,
      'itemId': fact.itemId,
      'restored': fact.isRestored,
      'definedAt': _at(fact.definedAt),
    },
  };

  static Map<String, Object?> _encodeAnchor(BalanceAnchor anchor) => {
    'amountCents': anchor.amount.cents,
    'on': '${anchor.on}',
    'covered': [...anchor.covered],
    'definedAt': _at(anchor.definedAt),
  };

  /// O fato do tipo [type] gravado em [payload].
  static MoneyFact decode(String type, Map<String, Object?> payload) =>
      switch (type) {
        balanceInformed => _balance(payload),
        billLinked => _bill(payload),
        settlementUndone => SettlementUndone(
          JsonReader(
            payload,
            allowed: const {'settlementId'},
          ).string('settlementId', maxLength: 64),
        ),
        goalDefined => _goal(payload),
        goalMoved => _deposit(payload),
        coachNoted => _note(payload),
        itemRetired => _retired(payload),
        _ => throw FormatException('fato: $type'),
      };

  static Map<String, Object?> _encodeGoal(SavingsGoal goal) => {
    'id': goal.id,
    'name': goal.name,
    'targetCents': goal.target.cents,
    'byMonth': goal.byMonth?.toString(),
    'closed': goal.isClosed,
    'definedAt': _at(goal.definedAt),
  };

  static Map<String, Object?> _encodeNote(CoachNote note) => {
    'id': note.id,
    'kind': note.kind.name,
    'text': note.text,
    'reviewOn': note.reviewOn?.toString(),
    'closed': note.isClosed,
    'kept': note.wasKept,
    'definedAt': _at(note.definedAt),
  };

  static MoneyFact _balance(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {'amountCents', 'on', 'covered', 'definedAt'},
    );
    return BalanceInformed(
      BalanceAnchor(
        amount: Money.fromCents(body.integer('amountCents')),
        on: _day(body, 'on'),
        covered: {
          for (final id in body.optionalList('covered', maxItems: _maxCovered))
            if (id is String && id.isNotEmpty && id.length <= 96)
              id
            else
              throw const FormatException('movimento coberto'),
        },
        definedAt: _instant(body),
      ),
    );
  }

  static MoneyFact _bill(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {
        'billId',
        'month',
        'entryId',
        'own',
        'undone',
        'definedAt',
      },
    );
    return BillLinked(
      BillPayment(
        billId: body.string('billId', maxLength: 64),
        month: _month(body.string('month')),
        entryId: body.string('entryId', maxLength: 64),
        isOwn: body.boolean('own', orElse: false),
      ),
      isUndone: body.boolean('undone', orElse: false),
      definedAt: _instant(body),
    );
  }

  static MoneyFact _goal(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {
        'id',
        'name',
        'targetCents',
        'byMonth',
        'closed',
        'definedAt',
      },
    );
    final by = body.optionalString('byMonth');
    final target = Money.fromCents(body.integer('targetCents'));
    if (!target.isPositive) throw const FormatException('valor da meta');
    return GoalDefined(
      SavingsGoal(
        id: body.string('id', maxLength: 48),
        name: body.string('name', maxLength: SavingsGoal.maxName),
        target: target,
        byMonth: by == null ? null : _month(by),
        isClosed: body.boolean('closed', orElse: false),
        definedAt: _instant(body),
      ),
    );
  }

  static MoneyFact _deposit(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {'id', 'goalId', 'amountCents', 'on'},
    );
    final amount = Money.fromCents(body.integer('amountCents'));
    if (amount.isZero) throw const FormatException('valor guardado');
    return GoalMoved(
      GoalDeposit(
        id: body.string('id', maxLength: 64),
        goalId: body.string('goalId', maxLength: 48),
        amount: amount,
        on: _day(body, 'on'),
      ),
    );
  }

  static MoneyFact _note(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {
        'id',
        'kind',
        'text',
        'reviewOn',
        'closed',
        'kept',
        'definedAt',
      },
    );
    return CoachNoted(
      CoachNote(
        id: body.string('id', maxLength: 48),
        kind: EntryCodec.named(CoachNoteKind.values, body.string('kind')),
        text: body.string('text', maxLength: CoachNote.maxText),
        reviewOn: payload['reviewOn'] == null ? null : _day(body, 'reviewOn'),
        isClosed: body.boolean('closed', orElse: false),
        wasKept: payload['kept'] == null
            ? null
            : body.boolean('kept', orElse: false),
        definedAt: _instant(body),
      ),
    );
  }

  static MoneyFact _retired(Map<String, Object?> payload) {
    final body = JsonReader(
      payload,
      allowed: const {'kind', 'itemId', 'restored', 'definedAt'},
    );
    return ItemRetired(
      kind: EntryCodec.named(RetiredKind.values, body.string('kind')),
      itemId: body.string('itemId', maxLength: 64),
      isRestored: body.boolean('restored', orElse: false),
      definedAt: _instant(body),
    );
  }

  static String _at(DateTime at) => at.toUtc().toIso8601String();

  static LocalDate _day(JsonReader body, String field) =>
      EntryCodec.parseDate(body.string(field, maxLength: 10));

  static BudgetMonth _month(String text) =>
      EntryCodec.parseDate('$text-01').budgetMonth;

  static DateTime _instant(JsonReader body) =>
      body.optionalInstant('definedAt') ??
      (throw const FormatException('carimbo'));
}
