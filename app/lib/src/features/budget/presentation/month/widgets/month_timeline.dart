import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// "Vencimentos do mês", no Meu mês (17/10/2026): as contas com dia, pagas e
/// a pagar, na linha do tempo — o mesmo "o que falta pagar" que a Juju
/// responde, à vista. Quem diz o que está pago é o domínio (`MonthBills`);
/// as contas chegam prontas do ViewModel da tela.
class MonthTimeline extends StatelessWidget {
  /// Cria a linha do tempo das contas [bills], vistas no dia [today].
  const new({required this.bills, required this.today, super.key});

  /// As contas do mês, pagas e a pagar, por data.
  final List<MonthBill> bills;

  /// Hoje, para dizer qual conta a pagar já venceu.
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    if (bills.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CajuiSectionTitle('Vencimentos do mês'),
        CajuiTimeline(items: [for (final bill in bills) _item(bill, today)]),
      ],
    );
  }

  static CajuiTimelineItem _item(MonthBill bill, LocalDate today) {
    final day = bill.dueOn.day;
    final late = !bill.paid && today.isAfter(bill.dueOn);
    return CajuiTimelineItem(
      title: bill.line.name,
      subtitle: switch ((bill.paid, late)) {
        (true, _) => 'vence dia $day · paga',
        (false, true) => 'venceu dia $day · a pagar',
        (false, false) => 'vence dia $day · a pagar',
      },
      cents: bill.line.amount.cents,
      mark: bill.paid
          ? CajuiTimelineMark.done
          : late
          ? CajuiTimelineMark.late
          : CajuiTimelineMark.pending,
    );
  }
}
