import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/home/home_next_bill.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';

/// O carrossel e a próxima conta, juntos porque um muda o outro: o "Paguei"
/// da conta desconta do saldo na mesma hora.
class HomeMoney extends StatefulWidget {
  /// Cria os números que [pages] monta com o que acabou de ser pago.
  const new({
    required this.pages,
    required this.labels,
    this.initialPage = 0,
    this.nextBill = true,
    this.readOnly = false,
    super.key,
  });

  /// As páginas do carrossel, dado o valor pago agora.
  final List<Widget> Function(int justPaid) pages;

  /// O nome de cada página.
  final List<String> labels;

  /// A página que abre à vista.
  final int initialPage;

  /// Se há conta em aberto para mostrar.
  final bool nextBill;

  /// Na consulta pela web, só mostra.
  final bool readOnly;

  @override
  State<HomeMoney> createState() => _HomeMoneyState();
}

class _HomeMoneyState extends State<HomeMoney> {
  int _justPaid = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomeNumbers.carousel(
        widget.pages(_justPaid),
        labels: widget.labels,
        initialPage: widget.initialPage,
      ),
      const SizedBox(height: CajuiSpacing.lg),
      if (widget.nextBill)
        HomeNextBill(
          readOnly: widget.readOnly,
          onPaid: (cents) => setState(() => _justPaid = cents),
        ),
    ],
  );
}
