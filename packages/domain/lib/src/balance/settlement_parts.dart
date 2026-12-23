import 'package:domain/src/balance/flow_group.dart';
import 'package:domain/src/balance/flow_item.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/card/card_statement_line.dart';
import 'package:domain/src/card/card_statement_lines.dart';
import 'package:domain/src/card/settlement.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/ledger/category.dart';
import 'package:domain/src/money/money.dart';

/// Abre o pagamento de uma fatura no que ela pagou (RN-1160).
///
/// "Fatura" não é destino de dinheiro: quem paga quer saber que foi mercado,
/// assinatura ou parcela.
abstract final class SettlementParts {
  /// O nome da linha: "Fatura Nubank".
  static String nameOf(Finances finances, Settlement settlement) {
    final card = finances.money.everyCard
        .where((card) => card.id == settlement.cardId)
        .firstOrNull;
    return card == null ? 'Fatura' : 'Fatura ${card.name}';
  }

  /// As partes do pagamento [settlement]. A soma é sempre o valor pago: o que
  /// passa das compras lançadas fica no grupo sem detalhe, e pagamento menor
  /// que a fatura se divide na proporção das compras.
  static List<FlowPart> of(Finances finances, Settlement settlement) {
    final lines = _linesOf(finances, settlement);
    final total = lines.fold(Money.zero, (sum, line) => sum + line.amount);
    final paid = settlement.amount;
    final covered = paid < total ? paid : total;
    final parts = [
      for (final (index, share) in _shares(lines, covered, total).indexed)
        if (share.isPositive) _part(finances, lines[index], share),
    ];
    final rest = paid - covered;
    return [
      ...parts,
      if (rest.isPositive)
        (
          group: FlowGroup.cardUndetailed,
          name: nameOf(finances, settlement),
          amount: rest,
        ),
    ];
  }

  /// A parte de uma compra de [category]. No dia a dia o que interessa é o
  /// tipo de gasto; nos outros grupos, o nome da conta.
  static FlowPart partOf(
    Category? category, {
    required String name,
    required Money amount,
  }) {
    final group = FlowGroup.of(category);
    final label = group == FlowGroup.daily ? category?.name ?? name : name;
    return (group: group, name: label, amount: amount);
  }

  static FlowPart _part(
    Finances finances,
    CardStatementLine line,
    Money share,
  ) => line.isInstallment
      ? (group: FlowGroup.debt, name: line.name, amount: share)
      : partOf(
          finances.categories[line.categoryId],
          name: line.name,
          amount: share,
        );

  static List<CardStatementLine> _linesOf(Finances finances, Settlement paid) {
    final card = finances.money.everyCard
        .where((card) => card.id == paid.cardId)
        .firstOrNull;
    if (card == null) return const [];
    // A fatura vence no mês em que fecha ou no seguinte (RN-304).
    for (final closing in [paid.dueMonth.previous, paid.dueMonth]) {
      final cycle = StatementCycle.closingIn(card, closing);
      if (cycle.dueMonth != paid.dueMonth) continue;
      return CardStatementLines.of(
        cycle,
        entries: finances.entries,
        debts: finances.debts,
      );
    }
    return const [];
  }

  /// Quanto de [covered] cabe a cada linha. Os centavos do arredondamento
  /// ficam na maior, que é a primeira.
  static List<Money> _shares(
    List<CardStatementLine> lines,
    Money covered,
    Money total,
  ) {
    if (lines.isEmpty) return const [];
    if (covered == total) return [for (final line in lines) line.amount];
    final shares = [
      for (final line in lines)
        Money.fromCents(line.amount.cents * covered.cents ~/ total.cents),
    ];
    final given = shares.fold(Money.zero, (sum, share) => sum + share);
    shares[0] += covered - given;
    return shares;
  }
}
