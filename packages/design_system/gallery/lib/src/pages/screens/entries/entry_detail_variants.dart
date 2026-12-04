import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_date_section.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// As telas que abrem ao tocar num lançamento: o detalhe, o cancelamento
/// armado e o estorno.
///
/// O exemplo é a padaria de hoje, R$ 12,50 no Pix, a primeira linha da
/// lista de Lançamentos.
abstract final class EntryDetailVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _detail(
      'Detalhe do lançamento',
      'O "por onde" tem seção própria, separada do "o quê" do topo: a forma '
          'de pagamento nunca ocupa o lugar da despesa.',
    ),
    _detail(
      'Cancelar armado',
      'Cancelar pede um segundo toque, e "Manter" fica logo embaixo: '
          'desistir é tão fácil quanto confirmar.',
      confirming: true,
    ),
    _detail(
      'Com estorno',
      'O que voltou aparece com o dia e em verde. Com tudo devolvido, '
          '"Registrar estorno" sai: não há mais o que voltar.',
      reversed: true,
    ),
    _reversal(),
  ];

  static const _name = 'Padaria Pão Quente';
  static const _cents = 1250;
  static const _gap = SizedBox(height: CajuiSpacing.sm);

  static ScreenVariant _detail(
    String label,
    String note, {
    bool confirming = false,
    bool reversed = false,
  }) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: 'Lançamento',
      onBack: DemoNav.pop(context),
      children: [
        ..._summary(reversed: reversed),
        const SizedBox(height: CajuiSpacing.section),
        ..._actions(confirming: confirming, reversed: reversed),
      ],
    ),
  );

  /// O quê, por onde foi pago e, se houve, o que voltou.
  static List<Widget> _summary({required bool reversed}) => [
    const CajuiStatCard(
      label: _name,
      cents: _cents,
      large: true,
      caption: 'Padaria · hoje',
    ),
    const CajuiSectionTitle('Por onde foi pago'),
    const CajuiListRow(title: 'Pix', trailing: CajuiAmountText(_cents)),
    if (reversed) ...[
      const CajuiSectionTitle('O que voltou'),
      const CajuiListRow(
        title: 'Voltou por Pix',
        subtitle: 'hoje',
        trailing: CajuiAmountText(_cents, tone: CajuiAmountTone.positive),
      ),
    ],
  ];

  static List<Widget> _actions({
    required bool confirming,
    required bool reversed,
  }) => [
    _button('Corrigir', CajuiButtonVariant.primary, DemoRoute.editSpend),
    if (!reversed) ...[
      _gap,
      _button(
        'Registrar estorno',
        CajuiButtonVariant.secondary,
        DemoRoute.reversal,
      ),
    ],
    _gap,
    if (confirming) ...[
      _button('Confirmar o cancelamento', CajuiButtonVariant.destructive),
      _gap,
      _button('Manter', CajuiButtonVariant.ghost),
    ] else
      _button(
        'Cancelar lançamento',
        CajuiButtonVariant.ghost,
        DemoRoute.entryCancel,
      ),
  ];

  /// O botão que abre [route]; sem ela, o que fecha a tela, como o
  /// "Manter" e o "Confirmar".
  static Widget _button(
    String label,
    CajuiButtonVariant variant, [
    DemoRoute? route,
  ]) => Builder(
    builder: (context) => CajuiButton(
      label: label,
      variant: variant,
      expand: true,
      onPressed: route == null
          ? DemoNav.pop(context)
          : DemoNav.to(context, route),
    ),
  );

  static void _typed(int _) {}

  static ScreenVariant _reversal() => ScreenVariant(
    label: 'Registrar estorno',
    note:
        'O estorno não mexe na compra: desconta do gasto no mês em que o '
        'dinheiro voltou. O valor já vem com o da compra.',
    builder: (context) => CajuiScreen(
      title: 'Registrar estorno',
      onBack: DemoNav.pop(context),
      footer: _button('Registrar estorno', CajuiButtonVariant.primary),
      children: [
        _explanation(context),
        const SizedBox(height: CajuiSpacing.lg),
        const CajuiAmountField(
          label: 'Quanto voltou',
          initialCents: _cents,
          onChanged: _typed,
        ),
        const SizedBox(height: CajuiSpacing.lg),
        const CaptureDateSection(),
      ],
    ),
  );

  static Widget _explanation(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'O estorno não mexe na compra de "$_name": ele desconta do gasto no '
      'mês em que o dinheiro voltou, e volta pela mesma forma de pagamento.',
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }
}
