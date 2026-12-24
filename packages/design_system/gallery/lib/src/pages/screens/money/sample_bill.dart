import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Uma conta de exemplo que responde como no app: "Paguei" resolve com um
/// toque, "Desfazer" volta atrás, e tocar na linha abre o pagamento, para
/// outro valor ou outro dia.
class SampleBill extends StatefulWidget {
  /// Cria a linha de [bill]. [onChanged] avisa se ela ficou paga.
  const new(this.bill, {this.onChanged, this.readOnly = false, super.key});

  /// A conta.
  final MoneyBill bill;

  /// Chamado a cada "Paguei" e a cada "Desfazer".
  final ValueChanged<bool>? onChanged;

  /// Na consulta pela web, a linha só mostra.
  final bool readOnly;

  @override
  State<SampleBill> createState() => _SampleBillState();
}

class _SampleBillState extends State<SampleBill> {
  late CajuiBillStatus _status = widget.bill.status;

  bool get _paid => _status == CajuiBillStatus.paid;

  void _turn() {
    final before = widget.bill.status;
    final open = before == CajuiBillStatus.paid ? CajuiBillStatus.open : before;
    final feedback = CajuiFeedbackScope.of(context);
    _paid ? feedback.undone() : feedback.saved();
    setState(() => _status = _paid ? open : CajuiBillStatus.paid);
    widget.onChanged?.call(_paid);
  }

  @override
  Widget build(BuildContext context) => CajuiBillRow(
    title: widget.bill.name,
    subtitle: _paid ? 'paga' : widget.bill.when,
    cents: widget.bill.cents,
    status: _status,
    actionLabel: widget.readOnly
        ? null
        : _paid
        ? 'Desfazer'
        : 'Paguei',
    onAction: _turn,
    onPressed: _paid || widget.readOnly
        ? null
        : DemoNav.to(context, DemoRoute.payBill),
  );
}
