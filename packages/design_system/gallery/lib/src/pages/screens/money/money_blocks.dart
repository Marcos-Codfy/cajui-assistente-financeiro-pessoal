import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';

/// Os blocos do "Paguei", na ordem do app.
abstract final class MoneyBlocks {
  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// O formulário de "Paguei"; com [likely], a pergunta "é este?" no alto.
  static List<Widget> payment(BuildContext context, {required bool likely}) => [
    if (likely) ...[_likely(context), _gap],
    CajuiAmountField(
      label: 'Quanto você pagou',
      initialCents: 9990,
      onChanged: (_) {},
    ),
    _gap,
    Wrap(
      spacing: CajuiSpacing.sm,
      runSpacing: CajuiSpacing.sm,
      children: [
        for (final name in const ['Pix', 'Débito', 'Boleto', 'Dinheiro'])
          CajuiChip(label: name, selected: name == 'Pix', onSelected: (_) {}),
      ],
    ),
  ];

  static Widget _likely(BuildContext context) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: 'Já existe um lançamento parecido.',
    meaning:
        'Internet, em 14 de out., ${BrlFormatter.format(9990)}. Se for este '
        'pagamento, ele já saiu do saldo.',
    primaryAction: CajuiNoticeAction(
      label: 'É este',
      onPressed: DemoNav.pop(context),
    ),
  );
}
