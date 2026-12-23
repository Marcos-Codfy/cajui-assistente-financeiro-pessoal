import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os blocos de Meu dinheiro e de "Paguei", na ordem do app.
abstract final class MoneyBlocks {
  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// O saldo, o que fica depois e as contas [bills].
  static List<Widget> summary(
    BuildContext context,
    List<MoneyBill> bills, {
    required int balance,
  }) {
    final open = bills.where((bill) => bill.status != CajuiBillStatus.paid);
    final toPay = open.fold(0, (sum, bill) => sum + bill.cents);
    return [
      _balance(balance),
      _gap,
      CajuiButton(
        label: 'Acertar o saldo',
        variant: CajuiButtonVariant.secondary,
        expand: true,
        onPressed: () {},
      ),
      _gap,
      _after(balance - toPay),
      const CajuiSectionTitle('Falta pagar'),
      _total(open.length, toPay),
      for (final bill in open) _row(context, bill),
      const CajuiSectionTitle('Já paguei'),
      for (final bill in bills)
        if (bill.status == CajuiBillStatus.paid) _row(context, bill),
    ];
  }

  static Widget _balance(int cents) => CajuiStatCard(
    label: 'Meu saldo',
    cents: cents,
    large: true,
    tone: CajuiAmountTone.positive,
    caption: 'O que há na conta hoje. Conta só sai daqui quando você paga.',
  );

  static Widget _total(int count, int cents) => CajuiListRow(
    title: 'Total em aberto',
    subtitle: count == 0
        ? 'Tudo pago neste mês.'
        : '$count contas em aberto · 1 venceu',
    trailing: CajuiAmountText(cents),
  );

  static Widget _after(int cents) => CajuiStatCard(
    label: 'Depois de pagar tudo',
    cents: cents,
    caption: 'É o que fica se você pagar as contas em aberto hoje.',
    sunken: true,
  );

  static Widget _row(BuildContext context, MoneyBill bill) => CajuiBillRow(
    title: bill.name,
    subtitle: bill.when,
    cents: bill.cents,
    status: bill.status,
    actionLabel: bill.status == CajuiBillStatus.paid ? 'Desfazer' : 'Paguei',
    onAction: bill.status == CajuiBillStatus.paid
        ? () {}
        : DemoNav.to(context, DemoRoute.payBill),
  );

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
        'Internet, ${BrlFormatter.format(9990)}, em 14 de out. Se for este '
        'pagamento, ele já saiu do saldo.',
    primaryAction: CajuiNoticeAction(
      label: 'É este',
      onPressed: DemoNav.pop(context),
    ),
  );
}
