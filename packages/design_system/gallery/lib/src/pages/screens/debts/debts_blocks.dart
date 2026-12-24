import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/debts/debt_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/sample_calendar.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';

/// Os blocos da lista de dívidas, montados como o app os monta.
///
/// O destaque é quando a pessoa fica livre. O empréstimo acaba em janeiro, e
/// a geladeira, que vem na fatura do Cartão roxo, em maio: é ela que manda
/// na data.
abstract final class DebtsBlocks {
  static String _brl(int cents) => BrlFormatter.format(cents);

  static const _cardPaid = 3;
  static const _cardTotal = 10;

  /// O que falta da geladeira: a parcela da próxima fatura e as seguintes.
  static int get _onCard =>
      CardSample.purple.installments.first.cents + CardSample.purple.committed;

  /// A lista do app: quando acaba, as dívidas em aberto, as que vêm dentro
  /// dos cartões e as quitadas embaixo.
  static List<Widget> list() => [
    _headline(DebtSample.loan.owed + _onCard),
    const CajuiSectionTitle('Minhas parcelas'),
    _row(DebtSample.loan),
    const CajuiSectionTitle('Dentro dos cartões'),
    _cardRow(),
    const CajuiFieldLabel(
      'Já estão na fatura. Aqui é só para você acompanhar.',
    ),
    const CajuiSectionTitle('Quitadas'),
    _row(DebtSample.phone),
  ];

  static Widget _headline(int left) => Builder(
    builder: (context) {
      final theme = CajuiTheme.of(context);
      final muted = theme.typography.label.copyWith(
        color: theme.colors.text.muted,
      );
      return CajuiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CajuiSpacing.xs,
          children: [
            Text('Livre das dívidas em', style: muted),
            Text(
              SampleCalendar.after(_cardTotal - _cardPaid),
              style: theme.typography.title.copyWith(
                color: theme.colors.intent.positive,
              ),
            ),
            Text('Faltam ${_brl(left)}', style: muted),
          ],
        ),
      );
    },
  );

  static Widget _row(DebtSample debt) => _line(
    ring: (debt.paid, debt.total),
    title: debt.creditor,
    subtitle: debt.owed == 0
        ? 'Quitada'
        : '${debt.paid} de ${debt.total} pagas · falta ${_brl(debt.owed)} · '
              'vence dia ${debt.dueDay}',
    cents: debt.owed == 0 ? null : debt.perMonth,
    route: debt.owed == 0 ? DemoRoute.paidDebt : DemoRoute.debtDetail,
  );

  static Widget _cardRow() {
    final line = CardSample.purple.installments.first;
    return _line(
      ring: (_cardPaid, _cardTotal),
      title: line.name,
      subtitle:
          '${CardSample.purple.name} · ${line.detail} · acaba em '
          '${SampleCalendar.after(_cardTotal - _cardPaid)}',
      cents: line.cents,
      route: DemoRoute.editInstallment,
    );
  }

  /// A linha de um parcelamento, com o anel do que já foi. O número está no
  /// texto, então o anel não o repete.
  static Widget _line({
    required (int, int) ring,
    required String title,
    required String subtitle,
    required int? cents,
    required DemoRoute route,
  }) {
    final (done, total) = ring;
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: Builder(
        builder: (context) => CajuiListRow(
          leading: CajuiProgressRing(
            done: done,
            total: total,
            size: CajuiSpacing.section,
            center: const SizedBox.shrink(),
          ),
          title: title,
          subtitle: subtitle,
          trailing: cents == null
              ? const CajuiIcon(CajuiIconData.chevronRight)
              : CajuiAmountText(cents),
          semanticLabel: '$title, $subtitle, abrir',
          onPressed: DemoNav.to(context, route),
        ),
      ),
    );
  }

  /// O ipê em flor: não ter dívida é o vazio que é boa notícia.
  static const Widget none = CajuiEmptyState(
    illustration: CajuiCerradoArt(CajuiCerrado.ipe),
    title: 'Nenhuma dívida cadastrada',
    message:
        'Dívida é só o que você paga em mais de um mês: parcelamento, carnê, '
        'conta atrasada ou rotativo do cartão. As parcelas dos seus cartões '
        'aparecem aqui sozinhas.',
  );

  /// O botão do pé, que a consulta pela web não mostra.
  static Widget get register => Builder(
    builder: (context) => CajuiButton(
      label: 'Cadastrar dívida',
      icon: CajuiIconData.plus,
      expand: true,
      onPressed: DemoNav.to(context, DemoRoute.newDebt),
    ),
  );
}
