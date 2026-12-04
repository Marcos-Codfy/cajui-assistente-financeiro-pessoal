import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_date_section.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O saldo do vale e o "Recebi": as duas telas em que entra dinheiro ou
/// vale, sempre separados (RN-111).
///
/// No exemplo entraram R$ 600,00 de vale e o mercado levou R$ 430,00 dele,
/// então o saldo é R$ 170,00.
abstract final class VoucherIncomeVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _voucher(settled: false),
    _voucher(settled: true),
    _income(voucher: false),
    _income(voucher: true),
  ];

  static const _balance = 17000;
  static const _gap = SizedBox(height: CajuiSpacing.lg);

  static void _typed(int _) {}

  static void _picked(bool _) {}

  static Widget _muted(BuildContext context, String text) {
    final theme = CajuiTheme.of(context);
    return Text(
      text,
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }

  static ScreenVariant _voucher({required bool settled}) => ScreenVariant(
    label: settled ? 'Vale acertado' : 'Saldo do vale',
    note: settled
        ? 'Acertar com a operadora não é gasto nem renda: a diferença só '
              'corrige o saldo, e o aviso some com um toque.'
        : 'O saldo é o que está lançado. Se a operadora diz outro, digita-se '
              'o dela e o Cajui acerta a diferença.',
    builder: (context) => CajuiScreen(
      title: 'Vale',
      overline: 'outubro de 2026',
      onBack: () {},
      footer: CajuiButton(
        label: 'Acertar o saldo',
        expand: true,
        onPressed: () {},
      ),
      children: [
        ..._numbers(),
        ..._check(context, settled: settled),
      ],
    ),
  );

  static List<Widget> _check(BuildContext context, {required bool settled}) => [
    const CajuiSectionTitle('Conferir com a operadora'),
    _muted(
      context,
      'Se o app da operadora mostra outro saldo, digite aqui. O Cajui '
      'acerta a diferença, que não conta como gasto nem como renda.',
    ),
    _gap,
    if (settled) ...[
      const CajuiNotice(
        what: r'Saldo acertado para R$ 170,00.',
        intent: CajuiNoticeIntent.positive,
      ),
      _gap,
    ],
    const CajuiAmountField(
      label: 'O app da operadora diz',
      initialCents: _balance,
      onChanged: _typed,
    ),
  ];

  static List<Widget> _numbers() => const [
    CajuiStatCard(
      label: 'Saldo do vale',
      cents: _balance,
      large: true,
      tone: CajuiAmountTone.accent,
      caption:
          'Pelo que está lançado: o que entrou de vale menos o que foi pago '
          'com ele. Não se soma ao dinheiro.',
    ),
    _gap,
    CajuiStatCard(
      label: 'Vale alimentação do mês',
      cents: 60000,
      caption: r'R$ 600,00 cobre o mercado neste mês',
      sunken: true,
    ),
  ];

  static ScreenVariant _income({required bool voucher}) => ScreenVariant(
    label: voucher ? 'Recebi no vale' : 'Recebi em dinheiro',
    note: voucher
        ? 'No vale não se escolhe o tipo: vale é sempre vale, e o saldo '
              'dele sobe sem mexer no dinheiro.'
        : 'Dinheiro extra pede uma linha do que foi; salário já tem nome. '
              '"Saldo da conta" é o que já estava no banco ao começar.',
    builder: (_) => CajuiScreen(
      title: 'Registrar recebimento',
      onBack: () {},
      footer: CajuiButton(label: 'Registrar', expand: true, onPressed: () {}),
      children: [
        _chips([('Em dinheiro', !voucher), ('No vale alimentação', voucher)]),
        _gap,
        CajuiAmountField(
          label: 'Quanto entrou',
          initialCents: voucher ? 60000 : 15000,
          onChanged: _typed,
        ),
        if (!voucher) ..._kind(),
        _gap,
        const CaptureDateSection(),
      ],
    ),
  );

  static List<Widget> _kind() => [
    _gap,
    _chips(const [
      ('Salário · Meu salário', false),
      ('Dinheiro extra', true),
      ('Saldo da conta', false),
    ]),
    _gap,
    const SampleTextField(
      label: 'O que foi (opcional)',
      text: 'Venda do bolo',
      hint: 'Venda, presente, reembolso',
    ),
  ];

  static Widget _chips(List<(String, bool)> chips) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final (label, selected) in chips)
        CajuiChip(label: label, selected: selected, onSelected: _picked),
    ],
  );
}
