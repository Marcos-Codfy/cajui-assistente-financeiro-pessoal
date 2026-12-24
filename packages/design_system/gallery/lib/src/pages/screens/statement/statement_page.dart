import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/common_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/card_form_variants.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';
import 'package:gallery/src/pages/screens/statement/cards_variants.dart';
import 'package:gallery/src/pages/screens/statement/closed_invoice.dart';
import 'package:gallery/src/pages/screens/statement/statement_blocks.dart';

/// Os cartões, em todos os estados que o app mostra: a fatura, com a fechada
/// e a próxima, a lista de cartões e os cadastros do cartão e da parcela.
class StatementPage extends StatelessWidget {
  /// Cria a página da fatura, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu.
  static const title = 'Cartões e fatura';

  /// O papel da tela no app.
  static const lead =
      'Cada cartão na cor do banco, a fatura que vence agora e o que já está '
      'na próxima: assinaturas, parcelas e compras. A fatura é uma soma, '
      'nunca uma despesa: cada compra já contou no mês em que foi feita.';

  @override
  Widget build(BuildContext context) {
    return ScreenStatePage(
      title: title,
      lead: lead,
      variants: variants(),
      initialIndex: initialIndex,
    );
  }

  /// Os estados, na ordem do seletor. Ficam fora do `build` para que a
  /// vitrine de estados mostre exatamente os mesmos, lado a lado.
  static List<ScreenVariant> variants() => [
    ..._main(),
    ..._checks(),
    ..._payments(),
    ...CardsVariants.all(),
    ...CardFormVariants.all(),
  ];

  static final String _card = CardSample.purple.name;

  static List<Widget> _filled({Widget? notice}) =>
      StatementBlocks.of(CardSample.purple, notice: notice);

  static List<ScreenVariant> _main() => [
    _variant(
      'Com dados',
      'RN-330 e RN-331: "Paguei a fatura" resolve com um toque e deixa '
          'desfazer. A próxima vem em três grupos, e a parcela diz em qual '
          'está: 4 de 10.',
      _filled(),
    ),
    _loading(),
    CommonVariants.serverError(_card),
    CommonVariants.offline(_card, _filled()),
    _variant(
      'Sem compras',
      'Cartão sem compra não é erro. O limite continua à vista, inteiro, e já '
          'dá para incluir uma parcela antiga.',
      [
        const ClosedInvoice(CardSample.unused),
        const SizedBox(height: CajuiSpacing.lg),
        ...StatementBlocks.unused,
      ],
    ),
  ];

  /// A conferência com o banco: a diferença só informa (RN-332, RN-344).
  static List<ScreenVariant> _checks() => [
    _variant(
      'Banco cobrou mais',
      'RN-332: a diferença é informada, sem ação. O app nunca cria despesa '
          'de ajuste.',
      _filled(notice: StatementBlocks.difference(6000)),
    ),
    _variant(
      'Banco cobrou menos',
      'RN-344: o banco cobrou menos que o calculado; pode ser um estorno.',
      _filled(notice: StatementBlocks.difference(-3000)),
    ),
    _variant(
      'Bate com o banco',
      'O total informado é igual ao calculado.',
      _filled(notice: StatementBlocks.matches),
    ),
  ];

  /// O pagamento e o limite.
  static List<ScreenVariant> _payments() => [
    _variant(
      'Paga',
      'RN-340: pagar não é despesa. Paga por inteiro, o botão vira "Desfazer '
          'pagamento".',
      StatementBlocks.of(CardSample.green),
      card: CardSample.green,
    ),
    _variant(
      'Paga em parte',
      'RN-342: o que falta pagar fica em aberto, à vista.',
      StatementBlocks.of(CardSample.partial),
    ),
    _variant(
      'Passou do limite',
      'RN-305: passar do limite não vira alarme. O medidor enche e a frase '
          'diz quanto passou.',
      StatementBlocks.of(CardSample.over),
    ),
  ];

  /// A fatura de [card], com o lápis que o corrige no alto.
  static ScreenVariant _variant(
    String label,
    String note,
    List<Widget> children, {
    CardSample card = CardSample.purple,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: card.name,
      overline: card.days,
      onBack: DemoNav.pop(context),
      trailing: CajuiIconButton(
        icon: CajuiIconData.pencil,
        semanticLabel: 'Corrigir cartão',
        onPressed: DemoNav.to(context, DemoRoute.editCard),
      ),
      children: children,
    ),
  );

  /// A espera do app: o título já no lugar e o esqueleto da fatura.
  static ScreenVariant _loading() => ScreenVariant(
    label: 'Carregando',
    note: 'O nome do cartão já no lugar, e o esqueleto com a forma da fatura.',
    builder: (context) => CajuiScreen(
      title: _card,
      onBack: DemoNav.pop(context),
      children: const [
        CajuiSkeleton(height: 120),
        SizedBox(height: CajuiSpacing.lg),
        CajuiSkeleton(height: 56),
        SizedBox(height: CajuiSpacing.sm),
        CajuiSkeleton(height: 56),
      ],
    ),
  );
}
