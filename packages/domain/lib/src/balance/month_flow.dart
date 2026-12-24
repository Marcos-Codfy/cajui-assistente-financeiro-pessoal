import 'package:domain/src/balance/cash_movements.dart';
import 'package:domain/src/balance/flow_group.dart';
import 'package:domain/src/balance/flow_item.dart';
import 'package:domain/src/balance/settlement_parts.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/income/income_receipt.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender.dart';
import 'package:meta/meta.dart';

/// A conta do mês, linha por linha: o que entrou e o que saiu da conta
/// (RN-1160 e RN-1161).
///
/// Só conta dinheiro que se moveu. Compra no crédito aparece quando a fatura
/// é paga, e conta em aberto não aparece: os totais são os mesmos do saldo.
@immutable
final class MonthFlow {
  const new _({required this.cameIn, required this.wentOut});

  /// Um mês sem movimento.
  const new empty() : cameIn = const [], wentOut = const [];

  /// A conta de [month].
  factory of(Finances finances, BudgetMonth month) => MonthFlow._(
    cameIn: _newestFirst(_incomes(finances, month)),
    wentOut: _newestFirst(_expenses(finances, month)),
  );

  /// As entradas, da mais nova para a mais antiga.
  final List<FlowItem> cameIn;

  /// As saídas, da mais nova para a mais antiga.
  final List<FlowItem> wentOut;

  /// Quanto entrou.
  Money get totalIn => _sum(cameIn);

  /// Quanto saiu.
  Money get totalOut => _sum(wentOut);

  /// Quanto foi para [group].
  Money spentOn(FlowGroup group) =>
      partsOf(group).fold(Money.zero, (sum, part) => sum + part.amount);

  /// O que há dentro de [group], do maior para o menor, somando os de mesmo
  /// nome.
  List<FlowPart> partsOf(FlowGroup group) {
    final byName = <String, Money>{};
    for (final item in wentOut) {
      for (final part in item.parts) {
        if (part.group != group) continue;
        byName[part.name] = (byName[part.name] ?? Money.zero) + part.amount;
      }
    }
    return [
      for (final MapEntry(:key, :value) in byName.entries)
        (group: group, name: key, amount: value),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }

  static Money _sum(List<FlowItem> items) =>
      items.fold(Money.zero, (sum, item) => sum + item.amount);

  static List<FlowItem> _newestFirst(Iterable<FlowItem> items) =>
      [...items]..sort((a, b) => b.on.compareTo(a.on));

  static Iterable<FlowItem> _incomes(Finances all, BudgetMonth month) sync* {
    for (final receipt in all.receipts) {
      if (receipt.tender != Tender.cash) continue;
      if (!month.contains(receipt.receivedOn)) continue;
      yield FlowItem(
        name: _receiptName(all, receipt),
        amount: receipt.amount,
        on: receipt.receivedOn,
      );
    }
    for (final reversal in all.reversals) {
      if (!month.contains(reversal.occurredOn)) continue;
      if (!CashMovements.leavesAccount(reversal.line)) continue;
      yield FlowItem(
        name: 'Estorno',
        amount: reversal.line.amount,
        on: reversal.occurredOn,
      );
    }
    for (final deposit in all.money.deposits) {
      if (!month.contains(deposit.on) || !deposit.amount.isNegative) continue;
      yield FlowItem(
        name: _goalName(all, deposit.goalId),
        amount: -deposit.amount,
        on: deposit.on,
      );
    }
  }

  static Iterable<FlowItem> _expenses(Finances all, BudgetMonth month) sync* {
    for (final entry in all.entries) {
      if (!month.contains(entry.occurredOn)) continue;
      final paid = CashMovements.paidNow(entry);
      if (paid.isPositive) yield _entry(all, entry, paid);
    }
    for (final settlement in all.money.settlements) {
      if (!month.contains(settlement.paidOn)) continue;
      yield FlowItem(
        name: SettlementParts.nameOf(all, settlement),
        amount: settlement.amount,
        on: settlement.paidOn,
        parts: SettlementParts.of(all, settlement),
      );
    }
    for (final deposit in all.money.deposits) {
      if (!month.contains(deposit.on) || !deposit.amount.isPositive) continue;
      final name = _goalName(all, deposit.goalId);
      yield FlowItem(
        name: name,
        amount: deposit.amount,
        on: deposit.on,
        parts: [(group: FlowGroup.savings, name: name, amount: deposit.amount)],
      );
    }
  }

  static FlowItem _entry(Finances all, Entry entry, Money paid) {
    final category = all.categories[entry.categoryId];
    return FlowItem(
      name: entry.description,
      amount: paid,
      on: entry.occurredOn,
      parts: [
        SettlementParts.partOf(category, name: entry.description, amount: paid),
      ],
    );
  }

  /// O salário leva o nome dele; o dinheiro avulso, o que a pessoa anotou.
  static String _receiptName(Finances all, IncomeReceipt receipt) {
    final month = receipt.receivedOn.budgetMonth;
    final salary = all
        .planFor(month)
        .salaries
        .where((salary) => salary.id == receipt.sourceId)
        .firstOrNull;
    return salary?.name ?? receipt.note ?? 'Dinheiro avulso';
  }

  static String _goalName(Finances all, String goalId) =>
      all.money.goals.where((goal) => goal.id == goalId).firstOrNull?.name ??
      'Meta';
}
