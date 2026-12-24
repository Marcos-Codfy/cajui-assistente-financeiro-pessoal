import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/income/income_receipt.dart';
import 'package:domain/src/income/income_source.dart';
import 'package:domain/src/money/money.dart';
import 'package:domain/src/money/tender.dart';
import 'package:meta/meta.dart';

/// Um salário num mês: já caiu, ou ainda é esperado.
///
/// O esperado nunca entra no saldo (RN-1138): só conta quando a pessoa diz
/// que caiu.
@immutable
final class SalaryOfMonth {
  const new _(this.source, this.month, this.receipt);

  /// Os salários de [month], na ordem do dia esperado.
  static List<SalaryOfMonth> all(
    BudgetMonth month, {
    required Iterable<IncomeSource> sources,
    required Iterable<IncomeReceipt> receipts,
  }) => [
    for (final source in sources)
      if (source.isActiveIn(month))
        SalaryOfMonth._(source, month, _receiptOf(source, month, receipts)),
  ]..sort((a, b) => a.expectedOn.compareTo(b.expectedOn));

  /// A entrada ligada ao salário vale antes da avulsa parecida com ele.
  static IncomeReceipt? _receiptOf(
    IncomeSource source,
    BudgetMonth month,
    Iterable<IncomeReceipt> receipts,
  ) {
    final ofMonth = [
      for (final receipt in receipts)
        if (month.contains(receipt.receivedOn)) receipt,
    ];
    return ofMonth.where((r) => r.sourceId == source.id).firstOrNull ??
        ofMonth
            .where((r) => r.isOneOff && r.tender == Tender.cash)
            .where((r) => source.looksLike(r.amount, r.receivedOn))
            .firstOrNull;
  }

  /// O salário cadastrado.
  final IncomeSource source;

  /// O mês.
  final BudgetMonth month;

  /// A entrada que o registrou; nula enquanto ele não caiu.
  final IncomeReceipt? receipt;

  /// O dia em que se espera.
  LocalDate get expectedOn => month.dayClamped(source.expectedDay);

  /// Se já caiu.
  bool get hasArrived => receipt != null;

  /// O que caiu, ou o que se espera.
  Money get amount => receipt?.amount ?? source.expectedAmount;
}
