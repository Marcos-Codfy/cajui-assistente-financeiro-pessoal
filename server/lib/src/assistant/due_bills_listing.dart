import 'package:domain/domain.dart';
import 'package:server/src/assistant/server_finances.dart';
import 'package:server/src/ledger/ledger_state.dart';

/// O que falta pagar no mês, pela ferramenta `contas_a_pagar` da Juju: é a
/// mesma lista de "Meu dinheiro" (`MonthObligations`, RN-1134), com contas,
/// parcelas de dívida, faturas e dízimo. O `conta_id` de cada uma é o que o
/// `pagar_conta` recebe.
abstract final class DueBillsListing {
  /// O que está em aberto em [state], visto de [today].
  static List<Map<String, Object?>> of(LedgerState state, LocalDate today) {
    final money = ServerFinances.of(state).moneyOn(today);
    return [
      for (final item in money.open)
        {
          'conta_id': item.key,
          'conta': item.name,
          'tipo': _kinds[item.kind],
          'valor_centavos': item.open.cents,
          if (item.dueOn case final due?) 'vence': '$due',
          if (item.isLateOn(today)) 'vencida': true,
          'lancamento_parecido': ?item.likelyEntryId,
        },
    ];
  }

  static const Map<ObligationKind, String> _kinds = {
    ObligationKind.bill: 'conta fixa',
    ObligationKind.debt: 'parcela de dívida',
    ObligationKind.statement: 'fatura de cartão',
    ObligationKind.tithe: 'dízimo',
  };
}
