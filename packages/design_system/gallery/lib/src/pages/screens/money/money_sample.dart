import 'package:design_system/design_system.dart';

/// Uma conta de mentira em Meu dinheiro.
typedef MoneyBill = ({
  String name,
  String when,
  int cents,
  CajuiBillStatus status,
});

/// As contas de outubro, as mesmas do Meu mês: o total em aberto é o que o
/// Painel mostra em "Falta pagar".
abstract final class MoneySample {
  /// Outubro andando.
  static const List<MoneyBill> october = [
    (
      name: 'Internet',
      when: 'venceu dia 15',
      cents: 9990,
      status: CajuiBillStatus.late,
    ),
    (
      name: 'Streaming',
      when: 'vence dia 22',
      cents: 3990,
      status: CajuiBillStatus.open,
    ),
    (
      name: 'Banco Sol',
      when: 'parcela 7 de 12 · vence dia 25',
      cents: 21200,
      status: CajuiBillStatus.open,
    ),
    (
      name: 'Dízimo',
      when: 'sem dia marcado',
      cents: 42000,
      status: CajuiBillStatus.open,
    ),
    ..._paid,
  ];

  static const List<MoneyBill> _paid = [
    (
      name: 'Aluguel',
      when: 'paga',
      cents: 110000,
      status: CajuiBillStatus.paid,
    ),
    (name: 'Luz', when: 'paga', cents: 16540, status: CajuiBillStatus.paid),
    (name: 'Música', when: 'paga', cents: 2190, status: CajuiBillStatus.paid),
  ];

  /// O mesmo outubro com tudo pago.
  static final List<MoneyBill> allPaid = [
    for (final bill in october)
      (
        name: bill.name,
        when: 'paga',
        cents: bill.cents,
        status: CajuiBillStatus.paid,
      ),
  ];
}
