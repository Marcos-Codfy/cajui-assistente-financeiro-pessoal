import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';
import 'package:gallery/src/pages/screens/statement/closed_invoice.dart';

/// Os blocos da fatura, na ordem do app: a fechada com o "Paguei a fatura",
/// e a próxima em três grupos, assinaturas, parcelas e compras.
abstract final class StatementBlocks {
  static String _brl(int cents) => BrlFormatter.format(cents);

  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// A tela inteira de [card], com o [notice] da conferência com o banco.
  static List<Widget> of(CardSample card, {Widget? notice}) => [
    ClosedInvoice(card),
    if (notice != null) ...[_gap, notice],
    CajuiSectionTitle('Próxima fatura · fecha dia ${card.closingDay}'),
    CajuiListRow(
      title: 'Até agora',
      subtitle: 'Compra nova soma aqui',
      trailing: CajuiAmountText(card.next),
    ),
    ..._group(
      'Assinaturas, todo mês',
      CajuiIconData.repeat,
      card.subscriptions,
    ),
    ..._group(
      'Parcelas',
      CajuiIconData.calendar,
      card.installments,
      route: DemoRoute.editInstallment,
    ),
    _gap,
    _include,
    ..._group('Compras', CajuiIconData.receipt, card.purchases),
    if (card.committed > 0) ...[_gap, _committed(card.committed)],
  ];

  /// Um grupo da próxima fatura, com o total dele. Grupo vazio não aparece.
  static List<Widget> _group(
    String title,
    CajuiIconData icon,
    List<InvoiceLine> lines, {
    DemoRoute route = DemoRoute.entryDetail,
  }) => [
    if (lines.isNotEmpty) ...[
      CajuiSectionTitle(title),
      for (final line in lines)
        Builder(
          builder: (context) => CajuiListRow(
            leading: CajuiIcon(icon),
            title: line.name,
            subtitle: line.detail,
            trailing: CajuiAmountText(line.cents),
            semanticLabel: '${line.name}, ${_brl(line.cents)}, abrir',
            onPressed: DemoNav.to(context, route),
          ),
        ),
    ],
  ];

  static Widget get _include => Builder(
    builder: (context) => CajuiButton(
      label: 'Incluir parcela',
      icon: CajuiIconData.plus,
      variant: CajuiButtonVariant.secondary,
      expand: true,
      onPressed: DemoNav.to(context, DemoRoute.newInstallment),
    ),
  );

  static Widget _committed(int cents) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: 'Depois desta, ainda vêm ${_brl(cents)} em parcelas.',
    meaning: 'Elas já contam no limite tomado.',
  );

  /// A diferença para o total que o banco cobrou (RN-332 e RN-344): só
  /// informa, sem ação. O app nunca cria despesa de ajuste.
  static Widget difference(int unidentified) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what: unidentified > 0
        ? '${_brl(unidentified)} ainda não identificados.'
        : 'O banco cobrou ${_brl(-unidentified)} a menos que o calculado.',
    meaning: unidentified > 0
        ? 'Pode ser uma compra que falta lançar, ou juros e tarifa.'
        : 'Pode haver um estorno que ainda não foi lançado.',
  );

  /// O total bate com o do banco.
  static const Widget matches = CajuiNotice(
    intent: CajuiNoticeIntent.positive,
    what: 'O total bate com o do banco.',
  );

  /// O cajuí: o cartão que ainda não teve compra.
  static List<Widget> get unused => [
    const CajuiEmptyState(
      illustration: CajuiCerradoArt(CajuiCerrado.cashew),
      title: 'Nenhuma compra neste cartão',
      message:
          'Ao lançar um gasto, escolha este cartão em "Como pagou". A compra '
          'conta na categoria dela, no dia em que foi feita, e a fatura '
          'aparece aqui, já somada.',
    ),
    _gap,
    _include,
  ];
}
