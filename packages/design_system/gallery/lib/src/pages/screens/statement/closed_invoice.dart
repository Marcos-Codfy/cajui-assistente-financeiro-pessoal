import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';

/// A fatura que já fechou: o que falta pagar, o limite e o "Paguei a
/// fatura", que vira "Desfazer pagamento".
class ClosedInvoice extends StatefulWidget {
  /// Cria a fatura de [card].
  const new(this.card, {super.key});

  /// O cartão.
  final CardSample card;

  @override
  State<ClosedInvoice> createState() => _ClosedInvoiceState();
}

class _ClosedInvoiceState extends State<ClosedInvoice> {
  late bool _paid = widget.card.due == 0;

  CardSample get _card => widget.card;

  static String _brl(int cents) => BrlFormatter.format(cents);

  void _turn() {
    final feedback = CajuiFeedbackScope.of(context);
    _paid ? feedback.undone() : feedback.saved();
    setState(() => _paid = !_paid);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.sm,
    children: [
      _number(),
      if (_card.paid > 0 && !_paid) _partial(context),
      if (_card.closed > 0) ..._actions(context),
    ],
  );

  Widget _number() {
    final used = _card.used - (_paid ? _card.due : 0);
    final free = _card.limit - used;
    return CajuiStatCard(
      label: switch (_card.closed) {
        0 => 'Nenhuma fatura fechada',
        _ when _paid => 'Fatura de setembro · paga',
        _ => 'Fatura de setembro · vence dia ${_card.dueDay}',
      },
      cents: _paid ? 0 : _card.due,
      large: true,
      meter: (used / _card.limit).clamp(0, 1),
      caption: free < 0
          ? 'O tomado passou ${_brl(-free)} do limite de ${_brl(_card.limit)}.'
          : '${_brl(free)} livres de ${_brl(_card.limit)}',
    );
  }

  Widget _partial(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'Pago ${_brl(_card.paid)}. Em aberto: ${_brl(_card.due)}.',
      style: theme.typography.label.copyWith(color: theme.colors.text.muted),
    );
  }

  List<Widget> _actions(BuildContext context) => [
    CajuiButton(
      label: _paid ? 'Desfazer pagamento' : 'Paguei a fatura',
      icon: _paid ? null : CajuiIconData.check,
      variant: _paid
          ? CajuiButtonVariant.secondary
          : CajuiButtonVariant.primary,
      expand: true,
      onPressed: _turn,
    ),
    if (!_paid)
      CajuiButton(
        label: 'Paguei outro valor',
        variant: CajuiButtonVariant.ghost,
        expand: true,
        onPressed: DemoNav.to(context, DemoRoute.payment),
      ),
  ];
}
