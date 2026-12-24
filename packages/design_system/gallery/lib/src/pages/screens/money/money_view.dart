import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/money/sample_bill.dart';

/// O Meu dinheiro que responde: marcar uma conta a leva para "Já paguei",
/// desconta do saldo e do total em aberto, e desfazer devolve.
class MoneyView extends StatefulWidget {
  /// Cria a tela com [bills] e o [balance] de antes de qualquer toque.
  const new(this.bills, {required this.balance, super.key});

  /// As contas do mês.
  final List<MoneyBill> bills;

  /// O saldo.
  final int balance;

  @override
  State<MoneyView> createState() => _MoneyViewState();
}

class _MoneyViewState extends State<MoneyView> {
  late final Set<MoneyBill> _paid = {
    for (final bill in widget.bills)
      if (bill.status == CajuiBillStatus.paid) bill,
  };

  late final int _atStart = _sum(_paid);

  static int _sum(Iterable<MoneyBill> bills) =>
      bills.fold(0, (sum, bill) => sum + bill.cents);

  @override
  Widget build(BuildContext context) {
    final open = widget.bills.where((bill) => !_paid.contains(bill));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _balance(widget.balance + _atStart - _sum(_paid)),
        const SizedBox(height: CajuiSpacing.lg),
        CajuiButton(
          label: 'Acertar o saldo',
          variant: CajuiButtonVariant.secondary,
          expand: true,
          onPressed: () {},
        ),
        const CajuiSectionTitle('Falta pagar'),
        _total(open),
        for (final bill in open) _row(bill),
        const CajuiSectionTitle('Já paguei'),
        for (final bill in widget.bills)
          if (_paid.contains(bill)) _row(bill),
      ],
    );
  }

  /// A chave leva a linha de uma lista para a outra sem recomeçar o selo.
  Widget _row(MoneyBill bill) => SampleBill(
    bill,
    key: ValueKey(bill.name),
    onChanged: (paid) =>
        setState(() => paid ? _paid.add(bill) : _paid.remove(bill)),
  );

  static Widget _balance(int cents) => CajuiStatCard(
    label: 'Saldo',
    cents: cents,
    large: true,
    tone: CajuiAmountTone.positive,
    caption: 'O que há na conta hoje. Conta só sai daqui quando você paga.',
  );

  static Widget _total(Iterable<MoneyBill> open) {
    final late = open.where((bill) => bill.status == CajuiBillStatus.late);
    final count = open.length;
    return CajuiListRow(
      title: 'Total em aberto',
      subtitle: [
        switch (count) {
          0 => 'Tudo pago neste mês.',
          1 => '1 conta em aberto',
          _ => '$count contas em aberto',
        },
        if (late.isNotEmpty) '${late.length} venceu',
      ].join(' · '),
      trailing: CajuiAmountText(_sum(open)),
    );
  }
}
