import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/number_pair.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';

/// As telas em volta da fatura: a lista de cartões, de onde se chega a ela,
/// e o pagamento de outro valor.
abstract final class CardsVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [_wallet(), _empty(), _payment()];

  static const List<CardSample> _cards = [CardSample.purple, CardSample.green];

  static int _sum(int Function(CardSample card) of) =>
      _cards.fold(0, (sum, card) => sum + of(card));

  static ScreenVariant _wallet() => ScreenVariant(
    label: 'Lista de cartões',
    note:
        'A soma do que vence agora e do que já está na próxima, e cada cartão '
        'na cor do banco. Tocar na linha abre a fatura. O cartão é por onde '
        'se paga, nunca o que se gastou (RN-301).',
    builder: (context) => CajuiScreen(
      title: 'Cartões de crédito',
      onBack: DemoNav.pop(context),
      footer: _register(context),
      children: [
        NumberPair(
          left: ('A pagar agora', CajuiAmountText(_sum((card) => card.due))),
          right: ('Já na próxima', CajuiAmountText(_sum((card) => card.next))),
        ),
        const SizedBox(height: CajuiSpacing.lg),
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
      footer: _register(context),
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
        'RN-340: para quem pagou um valor diferente do total. O campo já vem '
        'com o que falta; "Somar outro valor" junta mais de um pagamento.',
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
          CajuiAmountField(
            label: 'Quanto foi pago',
            initialCents: CardSample.purple.due,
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

  static Widget _register(BuildContext context) => CajuiButton(
    label: 'Cadastrar cartão',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: DemoNav.to(context, DemoRoute.newCard),
  );

  /// O cartão em 3D e, embaixo, a linha que abre a fatura dele.
  static Widget _card(BuildContext context, CardSample card) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
        child: CajuiCreditCard3D(
          name: card.name,
          detail: card.days,
          usedCents: card.used,
          limitCents: card.limit,
          skin: card.skin,
        ),
      ),
      CajuiListRow(
        leading: CajuiBankMark(skin: card.skin),
        title: card.due > 0 ? 'Vence dia ${card.dueDay}' : 'Fatura paga',
        subtitle: 'Próxima fatura: ${BrlFormatter.format(card.next)}',
        trailing: CajuiAmountText(card.due),
        semanticLabel: '${card.name}, ver a fatura',
        onPressed: DemoNav.to(context, DemoRoute.statement),
      ),
    ],
  );
}
