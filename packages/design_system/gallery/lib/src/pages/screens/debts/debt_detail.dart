import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/debts/debt_sample.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/money/sample_bill.dart';

/// Uma dívida por inteiro: o anel das parcelas pagas, quanto falta, a deste
/// mês e quanto antes ela acaba pagando um pouco mais. Marcar a parcela
/// avança o anel na hora.
class DebtDetail extends StatefulWidget {
  /// Cria o detalhe de [debt].
  const new(this.debt, {super.key});

  /// A dívida.
  final DebtSample debt;

  @override
  State<DebtDetail> createState() => _DebtDetailState();
}

class _DebtDetailState extends State<DebtDetail> {
  bool _paidNow = false;

  DebtSample get _debt => widget.debt;

  int get _paid => _debt.paid + (_paidNow ? 1 : 0);

  int get _left => _debt.total - _paid;

  static String _brl(int cents) => BrlFormatter.format(cents);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: CajuiProgressRing(
          done: _paid,
          total: _debt.total,
          semanticLabel: '$_paid de ${_debt.total} parcelas pagas',
        ),
      ),
      const SizedBox(height: CajuiSpacing.lg),
      CajuiStatCard(
        label: 'Ainda devo',
        cents: _debt.owedAfter(_paid),
        large: true,
        caption: _debt.owed == 0
            ? 'Quitada. Fica no histórico.'
            : 'Termina em ${_debt.endsIn}',
      ),
      if (_debt.owed > 0) ..._thisMonth(),
      ..._facts(),
      if (_debt.owed > 0) ...[_comesBack(), ..._sooner()],
    ],
  );

  List<Widget> _thisMonth() => [
    const CajuiSectionTitle('Parcela de outubro'),
    SampleBill(
      MoneySample.october.firstWhere((bill) => bill.name == _debt.creditor),
      onChanged: (paid) => setState(() => _paidNow = paid),
    ),
  ];

  List<Widget> _facts() => [
    const CajuiSectionTitle('Como está'),
    CajuiListRow(
      title: 'Por mês',
      subtitle: 'vence dia ${_debt.dueDay}',
      trailing: CajuiAmountText(_debt.perMonth),
    ),
  ];

  /// Só na reta final, quando a notícia está perto.
  Widget _comesBack() => Padding(
    padding: const EdgeInsets.only(top: CajuiSpacing.lg),
    child: CajuiNotice(
      intent: CajuiNoticeIntent.positive,
      what: 'Quando acabar, voltam ${_brl(_debt.perMonth)} por mês.',
      meaning: 'Faltam só $_left parcelas.',
    ),
  );

  /// Pagar um pouco mais por mês (RN-533). Valor que não muda o prazo não
  /// aparece.
  List<Widget> _sooner() => [
    const CajuiSectionTitle('Terminar antes'),
    for (final extra in const [5000, 10000, 20000])
      if (_debt.total - _debt.paid - _debt.paymentsWith(extra) case final saved
          when saved > 0)
        CajuiListRow(
          title: 'Pagando ${_brl(extra)} a mais por mês',
          subtitle:
              'termina ${saved == 1 ? '1 mês' : '$saved meses'} antes, em '
              '${_debt.paymentsWith(extra)} parcelas — conta sobre o que '
              'falta, sem juros',
        ),
  ];
}
