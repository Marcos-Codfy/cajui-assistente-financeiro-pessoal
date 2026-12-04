import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os blocos das dívidas, montados como o app os monta.
///
/// O mês é o mesmo do Início: o empréstimo, de R$ 212,00 por mês, está na
/// 8ª de 24 parcelas e ainda deve 16 — R$ 3.392,00. Com os R$ 900,00 da
/// geladeira que ainda vão vencer no cartão, o total é o R$ 4.292,00 que o
/// Início mostra. O carnê do celular já foi quitado e fica no histórico.
abstract final class DebtsBlocks {
  /// O credor da dívida em aberto.
  static const String loan = 'Empréstimo do banco';

  /// O credor da dívida quitada.
  static const String phone = 'Carnê do celular';

  static String _brl(int cents) => BrlFormatter.format(cents);

  static void _nothing() {}

  /// A linha de uma dívida, como na planilha: a posição na fila de
  /// quitação, o tipo, quanto ainda devo e quanto pago por mês.
  static Widget row(
    String creditor, {
    required int owed,
    required int perMonth,
    int? position,
  }) {
    final place = position == null ? '' : '$positionº · ';
    final headline = owed == 0
        ? 'Quitada'
        : 'Devo ${_brl(owed)} · ${_brl(perMonth)} por mês';
    final subtitle = '${place}Parcelado · $headline';
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: Builder(
        builder: (context) => CajuiListRow(
          title: creditor,
          subtitle: subtitle,
          trailing: const CajuiIcon(CajuiIconData.chevronRight),
          semanticLabel: '$creditor, $subtitle, abrir',
          onPressed: DemoNav.to(context, DemoRoute.debtDetail),
        ),
      ),
    );
  }

  /// A lista do app: as dívidas em aberto, o total no pé (RN-540) e as
  /// quitadas embaixo.
  static List<Widget> list() => [
    row(loan, owed: 339200, perMonth: 21200, position: 1),
    const _Owed(429200),
    const CajuiSectionTitle('Quitadas'),
    row(phone, owed: 0, perMonth: 12000),
  ];

  /// O ipê em flor: não ter dívida é o vazio que é boa notícia.
  static const Widget none = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.ipe),
    title: 'Nenhuma dívida cadastrada',
    message:
        'Dívida é só o que você paga em mais de um mês: parcelamento, carnê, '
        'conta atrasada ou rotativo do cartão. Compra no cartão paga inteira '
        'na fatura seguinte é gasto do mês.',
  );

  /// O botão do pé, que a consulta pela web não mostra.
  static const Widget register = CajuiButton(
    label: 'Cadastrar dívida',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: _nothing,
  );

  /// O número em destaque do detalhe: o saldo nominal (RN-510), com o
  /// medidor desde o começo (RN-541).
  static Widget owedCard({
    required int owed,
    required double meter,
    required String caption,
  }) => CajuiStatCard(
    label: 'Ainda devo',
    cents: owed,
    large: true,
    caption: caption,
    meter: meter,
  );

  /// "Como está": quanto sai por mês e quanto já foi pago.
  static List<Widget> facts({
    required int perMonth,
    required int dueDay,
    required int paid,
    required int total,
  }) => [
    const CajuiSectionTitle('Como está'),
    CajuiListRow(
      title: 'Por mês',
      subtitle: 'vence dia $dueDay · Empréstimo ou carnê',
      trailing: CajuiAmountText(perMonth),
    ),
    CajuiListRow(
      title: 'Já pago',
      subtitle: '$paid de $total parcelas',
      trailing: CajuiAmountText(paid * perMonth),
    ),
  ];

  /// "Terminar antes": pagar um pouco mais por mês, sobre o saldo nominal
  /// e sem juros (RN-533). Faltam 16 parcelas de R$ 212,00.
  static List<Widget> payoff() => [
    const CajuiSectionTitle('Terminar antes'),
    for (final (extra, saved, left) in const [
      (5000, 3, 13),
      (10000, 5, 11),
      (20000, 7, 9),
    ])
      CajuiListRow(
        title: 'Pagando ${_brl(extra)} a mais por mês',
        subtitle:
            'termina $saved meses antes, em $left parcelas — conta sobre o '
            'que falta, sem juros',
      ),
  ];
}

/// Quanto ainda devo, com as parcelas de cartão que ainda vão vencer
/// (RN-1032). Fica no pé da lista, e não em destaque.
class _Owed extends StatelessWidget {
  const new(this.total);

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.md),
      child: Text(
        'Quanto ainda devo, com as parcelas de cartão: '
        '${BrlFormatter.format(total)}',
        style: theme.typography.label.copyWith(color: theme.colors.text.muted),
      ),
    );
  }
}
