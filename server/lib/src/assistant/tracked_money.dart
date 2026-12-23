import 'package:domain/domain.dart';

/// Os salários e as dívidas como a Juju os recebe: o identificador que as
/// ferramentas pedem, o nome e o valor.
abstract final class TrackedMoney {
  /// Os salários da planilha, para "recebi o salário da Bia" cair no da Bia
  /// (registrar_renda com salario_id).
  static List<Map<String, Object?>> salaries(Finances finances) => [
    for (final salary in finances.plan.salaries)
      {
        'id': salary.id,
        'nome': salary.name,
        'esperado_centavos': salary.expectedAmount.cents,
        'dia': salary.expectedDay,
      },
  ];

  /// As dívidas com o que ainda se deve hoje, quantas parcelas já foram e
  /// quando acaba. Parcela no cartão fica de fora: ela se paga pela fatura, e
  /// vai junto do cartão dela.
  static List<Map<String, Object?>> debts(Finances finances, LocalDate today) =>
      [
        for (final debt in finances.debts)
          if (debt.kind != DebtKind.cardInstallment)
            _debt(DebtCalendar.asOf(debt, today), today),
      ];

  static Map<String, Object?> _debt(Debt debt, LocalDate today) {
    final owed = DebtCalendar.outstandingOn(debt, today);
    final hasEnd = owed.isPositive && debt.installmentAmount.isPositive;
    return {
      'id': debt.id,
      'credor': debt.creditor,
      'ainda_deve_centavos': owed.cents,
      if (debt.installmentAmount.isPositive)
        'por_mes': MoneyFormat.brl(debt.installmentAmount),
      if (debt.informedBalance == null)
        'pagas': '${debt.paidInstallments} de ${debt.totalInstallments}',
      if (hasEnd) 'termina_em': '${debt.payoffForecast}',
      'vence_dia': debt.dueDay,
    };
  }
}
