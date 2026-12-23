import 'package:domain/src/balance/bill_payment.dart';
import 'package:domain/src/balance/likely_payment.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/balance/statement_obligations.dart';
import 'package:domain/src/budget/budget_line.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/budget/line_group.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/debts/debt.dart';
import 'package:domain/src/debts/debt_kind.dart';
import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/ledger/entry.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender.dart';

/// Os compromissos de um mês, pagos e a pagar (RN-1134).
///
/// Quem diz que uma conta foi paga é a pessoa. O app não deduz pelo gasto
/// da categoria, como fazia antes: na dúvida ele pergunta (RN-1135).
final class MonthObligations {
  new _(this._finances, this._month)
    : _entries = {for (final e in _finances.entries) e.id: e} {
    final money = _finances.money;
    _likely = LikelyPayment(_finances.entries, {
      for (final payment in money.billPayments) payment.entryId,
      ...money.debtPayments.keys,
    });
  }

  /// Os compromissos de [month] em [finances], por vencimento; os sem dia
  /// ficam no fim.
  static List<Obligation> of(Finances finances, BudgetMonth month) {
    final build = MonthObligations._(finances, month);
    return [
      ...build._bills(),
      ...build._debts(),
      ...StatementObligations.of(finances, month),
      ?build._tithe(),
    ]..sort(_byDue);
  }

  /// Os de [today]: o mês corrente e o que ficou em aberto dos dois meses
  /// anteriores, só o que venceu depois de a pessoa informar o saldo.
  /// Antes disso o app não tem como saber o que foi pago.
  static List<Obligation> current(Finances finances, LocalDate today) {
    final month = today.budgetMonth;
    final since = finances.money.anchor?.on;
    return [
      if (since != null)
        for (final past in [month.addMonths(-2), month.previous])
          for (final item in of(finances, past))
            if (item.open.isPositive && _dueSince(item, since)) item,
      ...of(finances, month),
    ];
  }

  final Finances _finances;
  final BudgetMonth _month;
  final Map<String, Entry> _entries;
  late final LikelyPayment _likely;

  /// Contas fixas e assinaturas, menos as que vão na fatura de um cartão e
  /// as do vale, que é outra moeda.
  Iterable<Obligation> _bills() sync* {
    final cards = {for (final card in _finances.money.cards) card.id};
    for (final line in _finances.planFor(_month).lines) {
      if (!line.amount.isPositive || line.group == LineGroup.dayToDay) continue;
      final method = line.paymentMethodId;
      if (method == 'voucher' || cards.contains(method)) continue;
      yield _bill(line);
    }
  }

  Obligation _bill(BudgetLine line) {
    final paid = _paidFor(line.id);
    final day = line.dueDay;
    return Obligation(
      kind: ObligationKind.bill,
      id: line.id,
      name: line.name,
      amount: line.amount,
      month: _month,
      dueOn: day == null || day < 1 ? null : _month.dayClamped(day),
      paidAmount: paid ?? Money.zero,
      isPaid: paid != null,
      likelyEntryId: paid != null
          ? null
          : _likely.take(
              categoryId: line.categoryId,
              month: _month,
              amount: line.amount,
            ),
    );
  }

  /// O dízimo do que **entrou** no mês, e não do salário esperado.
  Obligation? _tithe() {
    final plan = _finances.planFor(_month);
    final due = plan.titheOf(_received);
    if (!due.isPositive) return null;
    final paid = _paidFor(BillPayment.titheId);
    return Obligation(
      kind: ObligationKind.tithe,
      id: BillPayment.titheId,
      name: 'Dízimo',
      amount: due,
      month: _month,
      paidAmount: paid ?? Money.zero,
      // Entrou mais dinheiro depois de pagar: falta a diferença.
      isPaid: paid != null && paid >= due,
    );
  }

  Money get _received => _finances.receipts
      .where((r) => r.tender == Tender.cash && _month.contains(r.receivedOn))
      .fold(Money.zero, (sum, r) => sum + r.amount);

  /// Quanto foi pago de [billId] no mês; nulo sem pagamento vivo.
  Money? _paidFor(String billId) {
    Money? total;
    for (final payment in _finances.money.billPayments) {
      if (payment.billId != billId || payment.month != _month) continue;
      final entry = _entries[payment.entryId];
      if (entry != null) total = (total ?? Money.zero) + entry.amount;
    }
    return total;
  }

  /// As parcelas do mês. A de compra no cartão é cobrada na fatura.
  Iterable<Obligation> _debts() sync* {
    for (final debt in _finances.debtsFor(_month)) {
      final amount = debt.installmentDueIn(_month);
      if (debt.kind == DebtKind.cardInstallment || !amount.isPositive) continue;
      yield _debt(debt, amount);
    }
  }

  Obligation _debt(Debt debt, Money amount) {
    final paid = _paidFor(debt.id) ?? _paidInstallment(debt.id);
    final isPaid = paid != null || _alreadyCounted(debt);
    return Obligation(
      kind: ObligationKind.debt,
      id: debt.id,
      name: debt.creditor,
      amount: amount,
      month: _month,
      dueOn: _month.dayClamped(debt.dueDay),
      paidAmount: paid ?? Money.zero,
      isPaid: isPaid,
      likelyEntryId: isPaid ? null : _likelyInstallment(amount),
      detail: debt.informedBalance == null
          ? 'Parcela ${debt.firstMonth.monthsUntil(_month) + 1} '
                'de ${debt.totalInstallments}'
          : null,
    );
  }

  Money? _paidInstallment(String debtId) {
    Money? total;
    for (final MapEntry(:key, :value) in _finances.money.debtPayments.entries) {
      final entry = _entries[key];
      if (value != debtId || entry == null) continue;
      if (!_month.contains(entry.occurredOn)) continue;
      total = (total ?? Money.zero) + entry.amount;
    }
    return total;
  }

  /// A parcela que a pessoa disse, no cadastro da dívida, já ter pago.
  bool _alreadyCounted(Debt debt) =>
      debt.informedBalance == null &&
      debt.paidInstallments > debt.firstMonth.monthsUntil(_month);

  String? _likelyInstallment(Money amount) {
    for (final category in _finances.categories.values) {
      if (category.block != Block.debt) continue;
      final id = _likely.take(
        categoryId: category.id,
        month: _month,
        amount: amount,
      );
      if (id != null) return id;
    }
    return null;
  }

  static bool _dueSince(Obligation item, LocalDate since) {
    final due = item.dueOn;
    return due != null && !due.isBefore(since);
  }

  static int _byDue(Obligation a, Obligation b) {
    final (dueA, dueB) = (a.dueOn, b.dueOn);
    if (dueA == null || dueB == null) {
      return (dueA == null ? 1 : 0) - (dueB == null ? 1 : 0);
    }
    final byDay = dueA.compareTo(dueB);
    return byDay != 0 ? byDay : a.name.compareTo(b.name);
  }
}
