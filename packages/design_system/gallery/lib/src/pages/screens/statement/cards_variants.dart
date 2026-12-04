import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/statement_blocks.dart';

/// As telas em volta da fatura: a lista de cartões, de onde se chega a ela,
/// e o pagamento, que sai do botão "Registrar pagamento".
///
/// Os números fecham com a fatura do exemplo: o Cartão roxo tem R$ 5.000,00
/// de limite e R$ 2.270,00 tomados, então sobram R$ 2.730,00.
abstract final class CardsVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [_wallet(), _empty(), _payment()];

  static const List<(String, String, int, int)> _cards = [
    (
      StatementBlocks.card,
      r'Usei R$ 1.240,00 este mês · sobra R$ 2.730,00',
      227000,
      500000,
    ),
    (
      'Cartão verde',
      r'Usei R$ 86,00 este mês · sobra R$ 1.914,00',
      8600,
      200000,
    ),
  ];

  static ScreenVariant _wallet() => ScreenVariant(
    label: 'Lista de cartões',
    note:
        'A porta para a fatura. Cada cartão vem em 3D com a linha de uso '
        'embaixo; tocar na linha abre a fatura. O cartão é por onde se paga, '
        'nunca o que se gastou (RN-301).',
    builder: (context) => CajuiScreen(
      title: 'Cartões de crédito',
      onBack: DemoNav.pop(context),
      footer: _register,
      children: [
        CajuiWalletStack(
          children: [for (final card in _cards) _card(context, card)],
        ),
      ],
    ),
  );

  static ScreenVariant _empty() => ScreenVariant(
    label: 'Nenhum cartão',
    note:
        'Sem cartão não é erro: o convite diz o que o Cajui pede — e o que '
        'nunca pede, o número do cartão.',
    builder: (context) => CajuiScreen(
      title: 'Cartões de crédito',
      onBack: DemoNav.pop(context),
      footer: _register,
      children: const [
        CajuiEmptyState(
          illustration: CajuiCerradoArt(CajuiCerrado.leaf),
          title: 'Nenhum cartão ainda',
          message:
              'Cadastre o cartão para pagar compras com ele. O Cajui só '
              'precisa do nome e dos dias de fechamento e de vencimento — '
              'nunca do número.',
        ),
      ],
    ),
  );

  static ScreenVariant _payment() => ScreenVariant(
    label: 'Pagamento da fatura',
    note:
        'RN-340: pagar a fatura não é despesa nova. O campo já vem com o que '
        'falta pagar; "Somar outro valor" junta mais de um pagamento.',
    builder: (context) {
      final theme = CajuiTheme.of(context);
      return CajuiScreen(
        title: 'Pagamento da fatura',
        onBack: DemoNav.pop(context),
        footer: _keep(context),
        children: [
          Text(
            'Pagar a fatura não é uma despesa nova: as compras já contaram '
            'quando foram feitas. Aqui o Cajui só registra que a fatura foi '
            'paga.',
            style: theme.typography.body.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          const SizedBox(height: CajuiSpacing.xl),
          const CajuiAmountField(
            label: 'Quanto foi pago',
            initialCents: StatementBlocks.closedTotal,
            onChanged: _typed,
          ),
        ],
      );
    },
  );

  /// O "Guardar" do pé, que fecha a tela como no app.
  static Widget _keep(BuildContext context) => CajuiButton(
    label: 'Guardar',
    expand: true,
    onPressed: DemoNav.pop(context),
  );

  static void _typed(int _) {}

  static final _register = CajuiButton(
    label: 'Cadastrar cartão',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: () {},
  );

  /// O cartão em 3D e, embaixo, a linha que abre a fatura dele.
  static Widget _card(BuildContext context, (String, String, int, int) card) {
    final (name, usage, used, limit) = card;
    const days = StatementBlocks.overline;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
          child: CajuiCreditCard3D(
            name: name,
            detail: days,
            usedCents: used,
            limitCents: limit,
          ),
        ),
        CajuiListRow(
          leading: const CajuiIcon(CajuiIconData.card),
          title: name,
          subtitle: '$usage · $days',
          trailing: const CajuiIcon(CajuiIconData.chevronRight),
          semanticLabel: '$name, ver a fatura',
          onPressed: DemoNav.to(context, DemoRoute.statement),
        ),
      ],
    );
  }
}
