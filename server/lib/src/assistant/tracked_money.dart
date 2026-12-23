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

  /// As dívidas que a Juju pode abater (`abater_divida`), com o que ainda se
  /// deve hoje. Parcela no cartão fica de fora: ela se paga pela fatura.
  static List<Map<String, Object?>> debts(Finances finances, LocalDate today) {
    return [
      for (final debt in finances.debts)
        if (debt.kind != DebtKind.cardInstallment)
          {
            'id': debt.id,
            'credor': debt.creditor,
            'ainda_deve_centavos': DebtCalendar.outstandingOn(
              debt,
              today,
            ).cents,
          },
    ];
  }
}
