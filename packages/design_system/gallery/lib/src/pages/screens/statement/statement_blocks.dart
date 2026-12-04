import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os blocos da fatura, montados como o app os monta: o limite livre, uma
/// seção por fatura — total, categorias, parcelas e pagamento — e o
/// "Alterar cartão" no fim.
///
/// O cartão roxo fecha no dia 28 e vence no dia 5. A gallery vive no começo
/// de outubro: a fatura de setembro já fechou e vence em 5 de outubro, e a
/// de outubro está aberta. A geladeira é a mesma das dívidas: R$ 150,00 por
/// mês, com R$ 900,00 ainda comprometidos (seis parcelas, a 5ª inclusa).
abstract final class StatementBlocks {
  /// O nome do cartão, que é o título da tela.
  static const String card = 'Cartão roxo';

  /// A linha de cima, com os dias do cartão.
  static const String overline = 'fecha dia 28 · vence dia 5';

  /// A fatura fechada: R$ 1.090,00 à vista e R$ 150,00 de parcela.
  static const int closedTotal = 124000;

  static String _brl(int cents) => BrlFormatter.format(cents);

  static void _nothing() {}

  /// O limite livre com o medidor do que está tomado (RN-305): as duas
  /// faturas e as quatro parcelas da geladeira que ainda vão vencer.
  static Widget limit({int taken = 227000, int limit = 500000}) {
    final over = taken - limit;
    return CajuiStatCard(
      label: 'Limite livre',
      cents: over > 0 ? 0 : limit - taken,
      meter: over > 0 ? 1 : taken / limit,
      caption: over > 0
          ? 'O tomado passou ${_brl(over)} do limite de ${_brl(limit)}. '
                'Conta as faturas em aberto e as parcelas por vencer.'
          : '${_brl(taken)} tomados de ${_brl(limit)}: faturas em aberto e '
                'parcelas por vencer.',
    );
  }

  /// A fatura que já fechou, com o que [paid] já pagou dela e o [notice]
  /// da conferência com o banco, quando houver.
  static List<Widget> closed({int paid = 0, Widget? notice}) => section(
    title: 'Fatura fechada · vence em 5 de outubro',
    purchases: const [
      ('Mercado', 52000),
      ('Transporte', 31000),
      ('Lazer', 26000),
    ],
    installment: (5, 90000),
    paid: paid,
    notice: notice,
  );

  /// A fatura aberta: R$ 280,00 à vista e a 6ª parcela da geladeira.
  static List<Widget> open() => section(
    title: 'Fatura aberta · fecha em 28 de outubro, vence em 5 de novembro',
    purchases: const [('Mercado', 18000), ('Lazer', 10000)],
    installment: (6, 75000),
  );

  /// Uma fatura: o total, de que ele é feito por categoria (RN-331), a
  /// parcela com o que ainda está comprometido (RN-313) e o pagamento.
  static List<Widget> section({
    required String title,
    required List<(String, int)> purchases,
    required (int, int) installment,
    int paid = 0,
    Widget? notice,
  }) {
    final cash = purchases.fold(0, (sum, row) => sum + row.$2);
    final total = cash + 15000;
    return [
      CajuiStatCard(
        label: title,
        cents: total,
        caption: 'compras à vista ${_brl(cash)} · parcelas ${_brl(15000)}',
      ),
      for (final (name, cents) in purchases)
        CajuiListRow(
          title: name,
          subtitle: 'compras à vista nesta fatura',
          trailing: CajuiAmountText(cents),
        ),
      _installment(installment),
      ?notice,
      const SizedBox(height: CajuiSpacing.md),
      ..._payment(total, paid),
      const SizedBox(height: CajuiSpacing.section),
    ];
  }

  static Widget _installment((int, int) installment) {
    final (number, committed) = installment;
    return CajuiListRow(
      title: 'Geladeira',
      subtitle: 'parcela $number de 10 · ainda comprometido ${_brl(committed)}',
      trailing: const CajuiAmountText(15000),
    );
  }

  /// O que já foi pago só aparece em texto miúdo; o botão de pagar some
  /// quando não há mais nada em aberto (RN-340).
  static List<Widget> _payment(int total, int paid) => [
    if (paid > 0) _PaidLine(total: total, paid: paid),
    if (paid < total)
      Builder(
        builder: (context) => CajuiButton(
          label: 'Registrar pagamento',
          onPressed: DemoNav.to(context, DemoRoute.payment),
        ),
      ),
    const CajuiButton(
      label: 'Conferir com o banco',
      variant: CajuiButtonVariant.ghost,
      onPressed: _nothing,
    ),
  ];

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
  static const Widget noPurchases = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.cashew),
    title: 'Nenhuma compra neste cartão',
    message:
        'Ao lançar uma despesa, escolha este cartão em "Por onde foi pago". '
        'A compra conta na categoria dela, no dia em que foi feita; a fatura '
        'aparece aqui, calculada.',
  );

  /// O caminho para alterar o cartão — o limite muda com o banco.
  static const List<Widget> edit = [
    SizedBox(height: CajuiSpacing.lg),
    CajuiButton(
      label: 'Alterar cartão',
      variant: CajuiButtonVariant.ghost,
      onPressed: _nothing,
    ),
  ];
}

/// "Paga: R$ X." ou "Pago R$ X. Em aberto: R$ Y.", em texto miúdo.
class _PaidLine extends StatelessWidget {
  const new({required this.total, required this.paid});

  final int total;
  final int paid;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    String brl(int cents) => BrlFormatter.format(cents);
    return Text(
      paid >= total
          ? 'Paga: ${brl(paid)}.'
          : 'Pago ${brl(paid)}. Em aberto: ${brl(total - paid)}.',
      style: theme.typography.label.copyWith(color: theme.colors.text.muted),
    );
  }
}
