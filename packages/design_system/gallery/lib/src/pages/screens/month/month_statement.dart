import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/money/sample_bill.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';

/// "A conta", como no app e na planilha: o que entrou, o que saiu e o saldo,
/// linha por linha. O que falta pagar vem depois do saldo, porque ainda não
/// saiu dele.
class MonthStatement extends StatefulWidget {
  /// Cria a conta de [sample].
  const new(this.sample, {super.key});

  /// O mês.
  final MonthSample sample;

  @override
  State<MonthStatement> createState() => _MonthStatementState();
}

class _MonthStatementState extends State<MonthStatement> {
  /// O que foi marcado agora: passa de "Falta pagar" para "Saiu".
  final List<MonthLine> _paidNow = [];

  MonthSample get _sample => widget.sample;

  int get _justPaid => _paidNow.fold(0, (sum, line) => sum + line.cents);

  int get _wentOut => _sample.wentOut + _justPaid;

  static String _brl(int cents) => BrlFormatter.format(cents);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ..._side('Entrou', _sample.cameIn, _sample.income),
      ..._side('Saiu', [..._sample.cashOut, ..._paidNow], _wentOut),
      const SizedBox(height: CajuiSpacing.lg),
      _balance(),
      if (_sample.toPay > 0) ..._open(),
    ],
  );

  static List<Widget> _side(String title, List<MonthLine> lines, int total) => [
    CajuiSectionTitle(title),
    for (final line in lines)
      CajuiListRow(
        title: line.name,
        subtitle: line.when,
        trailing: CajuiAmountText(line.cents),
      ),
    CajuiListRow(
      title: 'Total que ${title.toLowerCase()}',
      trailing: CajuiRollingAmount(total),
    ),
  ];

  Widget _balance() {
    final balance = _sample.income - _wentOut;
    final negative = balance < 0;
    return CajuiStatCard(
      label: negative ? 'Saldo do mês, negativo' : 'Saldo do mês',
      cents: balance,
      large: true,
      tone: negative ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      caption: 'Entrou ${_brl(_sample.income)} · saiu ${_brl(_wentOut)}',
    );
  }

  List<Widget> _open() => [
    const CajuiSectionTitle('Falta pagar'),
    CajuiListRow(
      title: 'Total em aberto',
      subtitle: 'Só sai do saldo quando você marcar.',
      trailing: CajuiAmountText(_sample.toPay - _justPaid),
    ),
    for (final bill in MoneySample.october)
      if (bill.status != CajuiBillStatus.paid)
        SampleBill(bill, onChanged: (paid) => _mark(bill, paid: paid)),
  ];

  void _mark(MoneyBill bill, {required bool paid}) {
    final line = (name: bill.name, when: 'paga agora', cents: bill.cents);
    setState(() => paid ? _paidNow.add(line) : _paidNow.remove(line));
  }
}
