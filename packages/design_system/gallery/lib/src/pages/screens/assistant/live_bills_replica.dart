import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// As contas em aberto dentro da conversa: pagar baixa o total na hora, e a
/// conta fica no lugar, com o "Desfazer".
class LiveBillsReplica extends StatefulWidget {
  /// Cria a lista.
  const new({super.key});

  @override
  State<LiveBillsReplica> createState() => _LiveBillsReplicaState();
}

class _LiveBillsReplicaState extends State<LiveBillsReplica> {
  static const List<({int cents, int day, String name})> _bills = [
    (name: 'Internet', cents: 9990, day: 15),
    (name: 'Luz', cents: 14250, day: 18),
    (name: 'Academia', cents: 8900, day: 22),
  ];

  final _paid = <String>{};

  int get _open => _bills
      .where((bill) => !_paid.contains(bill.name))
      .fold(0, (sum, bill) => sum + bill.cents);

  void _toggle(String name) =>
      setState(() => _paid.remove(name) || _paid.add(name));

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _open > 0 ? 'Falta pagar' : 'Tudo pago neste mês',
            style: theme.typography.label.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          CajuiRollingAmount(_open, large: true),
          const SizedBox(height: CajuiSpacing.sm),
          for (final bill in _bills) _row(bill.name, bill.cents, bill.day),
        ],
      ),
    );
  }

  Widget _row(String name, int cents, int day) {
    final isPaid = _paid.contains(name);
    return CajuiBillRow(
      title: name,
      subtitle: isPaid ? 'paga hoje' : 'vence dia $day',
      cents: cents,
      status: isPaid ? CajuiBillStatus.paid : CajuiBillStatus.open,
      actionLabel: isPaid ? 'Desfazer' : 'Paguei',
      onAction: () => _toggle(name),
    );
  }
}
