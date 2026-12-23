import 'package:domain/src/budget/budget_line.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/card/card_statement_line.dart';
import 'package:domain/src/card/card_statement_lines.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// O que tem dentro de uma fatura, em grupos (RN-352): as compras, as
/// parcelas e as contas fixas do cartão que ainda não foram cobradas nela.
@immutable
final class CardStatementOutlook {
  const new _({
    required this.purchases,
    required this.installments,
    required this.upcoming,
  });

  /// A fatura de [cycle].
  factory of(StatementCycle cycle, {required Finances finances}) {
    final lines = CardStatementLines.of(
      cycle,
      entries: finances.entries,
      debts: finances.debts,
    );
    final purchases = [
      for (final line in lines)
        if (!line.isInstallment) line,
    ];
    return CardStatementOutlook._(
      purchases: purchases,
      installments: [
        for (final line in lines)
          if (line.isInstallment) line,
      ],
      upcoming: _notCharged(cycle, finances, purchases),
    );
  }

  /// Quanto a cobrança pode fugir do previsto: assinatura em dólar varia.
  static const _tolerancePercent = 15;

  /// As contas de "Minhas contas" pagas neste cartão que ainda não viraram
  /// compra na fatura. Cada compra cobre uma conta só: sem isto, a
  /// assinatura lançada aparecia duas vezes.
  static List<BudgetLine> _notCharged(
    StatementCycle cycle,
    Finances finances,
    List<CardStatementLine> purchases,
  ) {
    final free = [...purchases];
    final open = <BudgetLine>[];
    for (final line in finances.planFor(cycle.dueMonth).lines) {
      if (line.paymentMethodId != cycle.cardId) continue;
      if (!line.amount.isPositive) continue;
      final at = free.indexWhere((purchase) => _covers(purchase, line));
      at < 0 ? open.add(line) : free.removeAt(at);
    }
    return open;
  }

  static bool _covers(CardStatementLine purchase, BudgetLine line) {
    final gap = (purchase.amount.cents - line.amount.cents).abs();
    return purchase.categoryId == line.categoryId &&
        gap * 100 <= line.amount.cents * _tolerancePercent;
  }

  /// As compras à vista, da maior para a menor.
  final List<CardStatementLine> purchases;

  /// As parcelas cobradas nesta fatura.
  final List<CardStatementLine> installments;

  /// As contas fixas do cartão que ainda vão cair.
  final List<BudgetLine> upcoming;

  /// A soma das compras.
  Money get purchasesTotal => _sum(purchases);

  /// A soma das parcelas.
  Money get installmentsTotal => _sum(installments);

  /// A soma do que ainda vai cair.
  Money get upcomingTotal =>
      upcoming.fold(Money.zero, (sum, line) => sum + line.amount);

  /// Se não há nada nesta fatura.
  bool get isEmpty =>
      purchases.isEmpty && installments.isEmpty && upcoming.isEmpty;

  static Money _sum(List<CardStatementLine> lines) =>
      lines.fold(Money.zero, (sum, line) => sum + line.amount);
}
