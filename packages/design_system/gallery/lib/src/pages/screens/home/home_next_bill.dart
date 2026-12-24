import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/money/sample_bill.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// A próxima conta a vencer, com "Paguei" ali mesmo, e o caminho para as
/// outras.
class HomeNextBill extends StatelessWidget {
  /// Cria a chamada das contas de outubro.
  const new({this.readOnly = false, this.onPaid, super.key});

  /// Na consulta pela web, só mostra.
  final bool readOnly;

  /// Avisa quanto acabou de ser pago; zero depois de desfazer.
  final ValueChanged<int>? onPaid;

  @override
  Widget build(BuildContext context) {
    final open = [
      for (final bill in MoneySample.october)
        if (bill.status != CajuiBillStatus.paid) bill,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SampleBill(
          open.first,
          readOnly: readOnly,
          onChanged: (paid) => onPaid?.call(paid ? open.first.cents : 0),
        ),
        CajuiButton(
          label: 'Ver as ${open.length} contas em aberto',
          variant: CajuiButtonVariant.ghost,
          onPressed: DemoNav.to(context, DemoRoute.money),
        ),
        const SizedBox(height: CajuiSpacing.lg),
      ],
    );
  }
}
