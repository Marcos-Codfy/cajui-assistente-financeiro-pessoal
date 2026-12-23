import 'package:domain/src/balance/balance_anchor.dart';
import 'package:domain/src/balance/bill_payment.dart';
import 'package:domain/src/balance/goal_deposit.dart';
import 'package:domain/src/balance/retired_kind.dart';
import 'package:domain/src/coach/coach_note.dart';
import 'package:domain/src/goals/savings_goal.dart';
import 'package:meta/meta.dart';

/// Um fato do saldo real e do acompanhamento: o saldo informado, a conta
/// paga, a meta e a anotação da Juju.
///
/// O aparelho e o servidor leem os mesmos fatos e chegam aos mesmos números
/// por `MoneyFacts.of`. O identificador sai do conteúdo e do carimbo: o
/// mesmo fato, gravado duas vezes, entra uma.
@immutable
sealed class MoneyFact {
  const new();

  /// O identificador do fato.
  String get id;

  static String _stamp(DateTime at) =>
      at.toUtc().microsecondsSinceEpoch.toRadixString(36);
}

/// A pessoa informou o saldo do banco (RN-1131).
final class BalanceInformed extends MoneyFact {
  /// Registra [anchor].
  const new(this.anchor);

  /// O saldo.
  final BalanceAnchor anchor;

  @override
  String get id => 'balance-${MoneyFact._stamp(anchor.definedAt)}';
}

/// Um lançamento pagou uma conta, ou deixou de estar ligado a ela
/// (RN-1133).
final class BillLinked extends MoneyFact {
  /// Registra a ligação [payment]; com [isUndone], ela é desfeita e o
  /// lançamento continua como um gasto comum.
  const new(this.payment, {required this.definedAt, this.isUndone = false});

  /// Qual lançamento e qual conta.
  final BillPayment payment;

  /// Se a ligação foi desfeita.
  final bool isUndone;

  /// Quando foi dito. Para o mesmo lançamento, vale o mais novo.
  final DateTime definedAt;

  @override
  String get id => 'bill-${MoneyFact._stamp(definedAt)}-${payment.entryId}';
}

/// O pagamento de uma fatura foi desfeito: o dinheiro volta ao saldo, e a
/// fatura volta a estar em aberto.
final class SettlementUndone extends MoneyFact {
  /// Desfaz o pagamento [settlementId].
  const new(this.settlementId);

  /// O pagamento desfeito.
  final String settlementId;

  @override
  String get id => 'undo-settlement-$settlementId';
}

/// Uma meta foi criada, alterada ou encerrada (RN-1140).
final class GoalDefined extends MoneyFact {
  /// Registra [goal].
  const new(this.goal);

  /// A meta.
  final SavingsGoal goal;

  @override
  String get id => 'goal-${MoneyFact._stamp(goal.definedAt)}-${goal.id}';
}

/// Dinheiro foi guardado numa meta, ou tirado dela (RN-1141).
final class GoalMoved extends MoneyFact {
  /// Registra [deposit].
  const new(this.deposit);

  /// O movimento.
  final GoalDeposit deposit;

  @override
  String get id => 'goal-move-${deposit.id}';
}

/// A Juju anotou um combinado ou uma lembrança, ou a encerrou (RN-1150).
final class CoachNoted extends MoneyFact {
  /// Registra [note].
  const new(this.note);

  /// A anotação.
  final CoachNote note;

  @override
  String get id => 'note-${MoneyFact._stamp(note.definedAt)}-${note.id}';
}

/// Um cartão ou uma dívida saiu do cadastro, ou voltou para ele (RN-350).
///
/// O que já foi lançado continua no histórico: some só o que ainda viria.
final class ItemRetired extends MoneyFact {
  /// Tira do cadastro o item [itemId]; com [isRestored], ele volta.
  const new({
    required this.kind,
    required this.itemId,
    required this.definedAt,
    this.isRestored = false,
  });

  /// O tipo do item.
  final RetiredKind kind;

  /// O cartão ou a dívida.
  final String itemId;

  /// Se o item voltou ao cadastro.
  final bool isRestored;

  /// Quando foi dito. Para o mesmo item, vale o mais novo.
  final DateTime definedAt;

  @override
  String get id =>
      'retired-${kind.name}-${MoneyFact._stamp(definedAt)}-$itemId';
}
