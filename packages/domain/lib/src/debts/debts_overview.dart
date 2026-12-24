import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/card/card_statement_line.dart';
import 'package:domain/src/card/card_statement_lines.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/debts/debt_kind.dart';
import 'package:domain/src/debts/debt_progress.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Uma parcela dentro da fatura de um cartão.
typedef CardInstallmentLine = ({
  CreditCard card,
  CardStatementLine line,
  BudgetMonth endsIn,
});

/// Tudo o que ainda se deve, em dois grupos que não se misturam (RN-1035): as
/// dívidas pagas à parte e as parcelas que já vêm dentro das faturas.
@immutable
final class DebtsOverview {
  const new _({required this.mine, required this.onCards});

  /// As dívidas em [today].
  factory of(Finances finances, LocalDate today) {
    final current = {
      for (final item in finances.moneyOn(today).obligations)
        if (item.kind == ObligationKind.debt && item.month == today.budgetMonth)
          item.id: item,
    };
    return DebtsOverview._(
      mine: [
        for (final debt in _mine(finances, today))
          DebtProgress.of(debt, today: today, current: current[debt.id]),
      ],
      onCards: _onCards(finances, today),
    );
  }

  /// Na ordem em que a pessoa quer quitar, e as já quitadas no fim.
  static List<Debt> _mine(Finances finances, LocalDate today) {
    final open = finances.openDebtsOn(today);
    final openIds = {for (final debt in open) debt.id};
    return [
      for (final debt in [
        ...open,
        ...finances.debts.where((debt) => !openIds.contains(debt.id)),
      ])
        if (debt.kind != DebtKind.cardInstallment) debt,
    ];
  }

  static List<CardInstallmentLine> _onCards(
    Finances finances,
    LocalDate today,
  ) => [
    for (final card in finances.money.cards)
      if (StatementCycle.containing(card, today) case final cycle)
        for (final line in CardStatementLines.of(
          cycle,
          entries: finances.entries,
          debts: finances.debts,
        ))
          if (line.isInstallment)
            (
              card: card,
              line: line,
              endsIn: cycle.dueMonth.addMonths(line.total! - line.number!),
            ),
  ];

  /// As dívidas pagas à parte.
  final List<DebtProgress> mine;

  /// As parcelas da próxima fatura de cada cartão.
  final List<CardInstallmentLine> onCards;

  /// Se não há dívida nem parcela.
  bool get isEmpty => mine.isEmpty && onCards.isEmpty;

  /// As que ainda têm o que pagar.
  List<DebtProgress> get open => [
    for (final progress in mine)
      if (!progress.isDone) progress,
  ];

  /// As quitadas.
  List<DebtProgress> get done => [
    for (final progress in mine)
      if (progress.isDone) progress,
  ];

  /// Quanto falta ao todo, com as parcelas dos cartões a partir da próxima
  /// fatura.
  Money get left =>
      open.fold(Money.zero, (sum, progress) => sum + progress.left) +
      onCards.fold(Money.zero, (sum, item) => sum + leftOf(item));

  /// Quanto falta de uma parcela de cartão, contando a da próxima fatura.
  static Money leftOf(CardInstallmentLine item) =>
      item.line.amount * (item.line.total! - item.line.number! + 1);

  /// O mês em que a última acaba. Nulo sem dívida, ou quando uma delas não
  /// tem parcela por mês e por isso não tem fim previsto.
  BudgetMonth? get freeIn {
    BudgetMonth? last;
    final ends = [
      for (final progress in open) progress.endsIn,
      for (final item in onCards) item.endsIn,
    ];
    for (final end in ends) {
      if (end == null) return null;
      if (last == null || end.isAfter(last)) last = end;
    }
    return last;
  }
}
