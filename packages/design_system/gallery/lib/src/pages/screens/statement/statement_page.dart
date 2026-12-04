import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/common_variants.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';
import 'package:gallery/src/pages/screens/statement/cards_variants.dart';
import 'package:gallery/src/pages/screens/statement/statement_blocks.dart';

/// A fatura do cartão, em todos os estados que o app mostra: a tela tem o
/// nome do cartão, a fatura fechada e a aberta, e o limite livre. No fim, a
/// lista de cartões, de onde se chega à fatura, e o pagamento dela.
class StatementPage extends StatelessWidget {
  /// Cria a página da fatura, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar: a vitrine de estados abre direto no que
  /// foi tocado.
  final int initialIndex;

  /// O nome da tela, o mesmo do menu.
  static const title = 'Fatura do cartão';

  /// O papel da tela no app.
  static const lead =
      'A fatura é uma visão calculada, nunca uma despesa: cada compra já '
      'contou no mês em que foi feita. Pagar a fatura é uma liquidação.';

  static const String _card = StatementBlocks.card;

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
  ];

  static List<ScreenVariant> _main() => [
    _variant(
      'Com dados',
      'RN-330 e RN-331: a fatura fechada e a aberta, cada uma com o total, '
          'as categorias e as parcelas.',
      _both(),
    ),
    _loading(),
    CommonVariants.serverError(_card),
    CommonVariants.offline(_card, _both()),
    _variant(
      'Sem compras',
      'Cartão sem compra não é erro. O limite continua à vista, inteiro.',
      [
        StatementBlocks.limit(taken: 0),
        const SizedBox(height: CajuiSpacing.lg),
        StatementBlocks.noPurchases,
      ],
    ),
  ];

  /// A conferência com o banco: a diferença só informa (RN-332, RN-344).
  static List<ScreenVariant> _checks() => [
    _checked(
      'Banco cobrou mais',
      'RN-332: a diferença é informada, sem ação. O app nunca cria despesa '
          'de ajuste.',
      StatementBlocks.difference(6000),
    ),
    _checked(
      'Banco cobrou menos',
      'RN-344: o banco cobrou menos que o calculado; pode ser um estorno.',
      StatementBlocks.difference(-3000),
    ),
    _checked(
      'Bate com o banco',
      'O total informado é igual ao calculado.',
      StatementBlocks.matches,
    ),
  ];

  /// O pagamento e o limite.
  static List<ScreenVariant> _payments() => [
    _paid(
      'Paga',
      'RN-340: pagar não é despesa. Paga por inteiro, o botão de pagar some.',
      StatementBlocks.closedTotal,
    ),
    _paid(
      'Paga em parte',
      'RN-342: o que falta pagar fica em aberto, à vista.',
      40000,
    ),
    _variant(
      'Passou do limite',
      'RN-305: passar do limite não vira alarme. O medidor enche e a frase '
          'diz quanto passou.',
      [
        StatementBlocks.limit(taken: 527000),
        const SizedBox(height: CajuiSpacing.lg),
        ...StatementBlocks.closed(),
      ],
    ),
  ];

  /// A tela com [children] entre o topo do app e o "Alterar cartão".
  static ScreenVariant _variant(
    String label,
    String note,
    List<Widget> children,
  ) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: _card,
      overline: StatementBlocks.overline,
      onBack: DemoNav.pop(context),
      children: [...children, ...StatementBlocks.edit],
    ),
  );

  static List<Widget> _both({int paid = 0, Widget? notice}) => [
    StatementBlocks.limit(),
    const SizedBox(height: CajuiSpacing.lg),
    ...StatementBlocks.closed(paid: paid, notice: notice),
    ...StatementBlocks.open(),
  ];

  /// A fatura fechada depois de "Conferir com o banco".
  static ScreenVariant _checked(String label, String note, Widget notice) =>
      _variant(label, note, _both(notice: notice));

  static ScreenVariant _paid(String label, String note, int paid) =>
      _variant(label, note, _both(paid: paid));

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
