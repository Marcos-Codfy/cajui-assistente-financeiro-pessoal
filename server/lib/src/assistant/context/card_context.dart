import 'package:domain/domain.dart';

/// Os cartões ativos como a Juju os recebe: a fatura fechada, a próxima, os
/// dias que faltam e as parcelas que estão correndo (RN-1175).
///
/// O valor e o `conta_id` da fatura saem da mesma lista do "Falta pagar", para
/// a conversa e a tela nunca dizerem números diferentes.
final class CardContext {
  /// Monta o contexto sobre [finances], visto de [today]. [clean] mascara os
  /// nomes da casa nos textos livres (RN-732).
  const new(this.finances, this.today, {required this.clean});

  /// Os números da casa.
  final Finances finances;

  /// Hoje.
  final LocalDate today;

  /// Mascara um texto livre.
  final String Function(String text) clean;

  /// Quantas parcelas vão por cartão. As que ficam de fora ainda se acham
  /// pelo nome.
  static const maxInstallments = 12;

  /// Os cartões, um a um.
  List<Map<String, Object?>> all() => [
    for (final card in finances.money.cards) _card(card),
  ];

  Map<String, Object?> _card(CreditCard card) {
    final next = StatementCycle.containing(card, today);
    final closed = StatementCycle.containing(card, next.startsOn.addDays(-1));
    final installments = _installments(card, next);
    return {
      'id': card.id,
      'nome': card.name,
      'fecha_dia': card.closingDay,
      'vence_dia': card.dueDay,
      if (card.creditLimit case final limit?) 'limite': MoneyFormat.brl(limit),
      'fatura_fechada': ?_closed(card, closed),
      'proxima_fatura': {
        'valor': MoneyFormat.brl(_statement(next).total),
        'fecha': '${next.closesOn}',
        'faltam_dias': today.daysUntil(next.closesOn),
        'vence': '${next.dueOn}',
      },
      if (installments.isNotEmpty)
        'parcelas': installments.take(maxInstallments).toList(),
      if (installments.length > maxInstallments) 'ha_mais_parcelas': true,
    };
  }

  /// A última fatura que fechou; `null` quando não houve compra nela.
  Map<String, Object?>? _closed(CreditCard card, StatementCycle cycle) {
    final total = _statement(cycle).total;
    if (!total.isPositive) return null;
    final payments = [
      for (final settlement in finances.money.settlements)
        if (settlement.cardId == card.id &&
            settlement.dueMonth == cycle.dueMonth)
          settlement,
    ];
    final paid = payments.fold(Money.zero, (sum, each) => sum + each.amount);
    return {
      'valor': MoneyFormat.brl(total),
      'vence': '${cycle.dueOn}',
      if (paid >= total)
        'paga': true
      else
        'falta_pagar': MoneyFormat.brl(total - paid),
      'pagamento_id': ?payments.lastOrNull?.id,
    };
  }

  CardStatement _statement(StatementCycle cycle) => CardStatement.of(
    cycle,
    entries: finances.entries,
    reversals: finances.reversals,
    legacyInstallments: DebtSchedule.legacyCardInstallmentsDueIn(
      cycle.dueMonth,
      cardId: cycle.cardId,
      debts: finances.debts,
    ),
  );

  /// As parcelas da próxima fatura. A da compra antiga tem `parcela_id`, que
  /// as ferramentas corrigem e apagam; a da compra lançada no app tem o id do
  /// lançamento.
  List<Map<String, Object?>> _installments(
    CreditCard card,
    StatementCycle next,
  ) => [
    for (final line in CardStatementLines.of(
      next,
      entries: finances.entries,
      debts: finances.debts,
    ))
      if (line.number case final number?)
        {
          'parcela_id': ?line.debtId,
          'lancamento_id': ?line.entryId,
          'compra': clean(line.name),
          'parcela': '$number de ${line.total}',
          'valor': MoneyFormat.brl(line.amount),
        },
  ];
}
