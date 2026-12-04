import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/sample_text_field.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// "Minhas contas", que abre do Meu mês, e as telas que saem dela: o
/// salário e o vale do mês.
///
/// Os valores são os do outubro de exemplo: R$ 4.200,00 de renda e
/// R$ 600,00 de vale.
abstract final class MyBillsVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [
    _bills(),
    _salary('Salário', 'Meu salário', 420000, existing: true),
    _salary('Novo salário', '', 0, existing: false),
    _voucherAmount(),
  ];

  static void _typed(int _) {}

  static const _gap = SizedBox(height: CajuiSpacing.lg);

  static ScreenVariant _bills() => ScreenVariant(
    label: 'Minhas contas',
    note:
        'O plano do mês: só se mexe no que mudou. O vale fica na renda, mas '
        'com a frase que o separa do dinheiro (RN-111); a parcela vem da '
        'dívida e não se edita aqui.',
    builder: (context) => CajuiScreen(
      title: 'Minhas contas',
      overline: 'Só mexa no que mudou: o resto o app calcula',
      onBack: DemoNav.pop(context),
      depth: true,
      cinematic: true,
      children: [..._income(), ..._spending()],
    ),
  );

  /// O que sai: os grupos do plano e a parcela, que vem de Dívidas.
  static List<Widget> _spending() => [
    ..._group('Contas fixas', const [
      ('Aluguel', 'Moradia', 110000),
      ('Luz', 'Moradia', 18000),
      ('Internet', 'Moradia', 9990),
    ]),
    ..._group('Assinaturas', const [
      ('Streaming', 'Lazer', 3990),
      ('Música', 'Lazer', 2190),
    ]),
    ..._group('Dia a dia', const [
      ('Mercado', 'Mercado', 70000),
      ('Transporte', 'Transporte', 30000),
    ]),
    const CajuiSectionTitle('Parcelas de dívida'),
    const CajuiListRow(
      title: 'Loja de móveis',
      subtitle: 'Por mês · vem de Dívidas',
      trailing: CajuiAmountText(21200),
    ),
  ];

  static List<Widget> _income() => [
    const CajuiSectionTitle('Renda do mês'),
    _row(
      'Meu salário',
      'Salário · cai no dia 5',
      420000,
      route: DemoRoute.salary,
    ),
    _add('Adicionar quem recebe salário', route: DemoRoute.newSalary),
    _row(
      'Vale alimentação',
      'Não é dinheiro: só compra comida',
      60000,
      route: DemoRoute.voucherMonth,
    ),
    _add('Registrar dinheiro extra deste mês', route: DemoRoute.income),
  ];

  static List<Widget> _group(
    String title,
    List<(String, String, int)> lines,
  ) => [
    CajuiSectionTitle(title),
    for (final (name, category, cents) in lines) _row(name, category, cents),
    _add('Adicionar em ${title.toLowerCase()}'),
  ];

  /// A linha do plano. As contas, assinaturas e o dia a dia abrem no app
  /// uma tela de edição que a gallery não replica: sem [route], o toque
  /// fica parado.
  static Widget _row(
    String title,
    String subtitle,
    int cents, {
    DemoRoute? route,
  }) => Builder(
    builder: (context) => CajuiListRow(
      title: title,
      subtitle: subtitle,
      trailing: CajuiAmountText(cents),
      semanticLabel: '$title, $subtitle, ${BrlFormatter.format(cents)}',
      onPressed: route == null ? () {} : DemoNav.to(context, route),
    ),
  );

  static Widget _add(String label, {DemoRoute? route}) => Builder(
    builder: (context) => CajuiListRow(
      title: label,
      leading: const CajuiIcon(CajuiIconData.plus),
      semanticLabel: label,
      onPressed: route == null ? () {} : DemoNav.to(context, route),
    ),
  );

  static ScreenVariant _salary(
    String label,
    String name,
    int cents, {
    required bool existing,
  }) => ScreenVariant(
    label: label,
    note: existing
        ? 'Só o que é certo receber: hora extra entra depois, como '
              'dinheiro extra. "Tirar este salário" só aparece quando já '
              'existe um.'
        : 'Mais de um salário na casa: cada um tem nome e dia em que cai.',
    builder: (context) => CajuiScreen(
      title: existing ? name : 'Novo salário',
      onBack: DemoNav.pop(context),
      footer: _salaryActions(existing: existing),
      children: _salaryFields(name, cents, existing: existing),
    ),
  );

  static List<Widget> _salaryFields(
    String name,
    int cents, {
    required bool existing,
  }) => [
    SampleTextField(
      label: 'De quem',
      text: name,
      hint: 'Meu salário, salário da esposa',
    ),
    _gap,
    CajuiAmountField(
      label: 'Quanto entra por mês',
      initialCents: cents,
      helper: 'Só o que é certo receber',
      onChanged: _typed,
    ),
    _gap,
    SampleTextField(label: 'Dia em que cai', text: existing ? '5' : ''),
  ];

  static Widget _salaryActions({required bool existing}) => Builder(
    builder: (context) => _salaryButtons(context, existing: existing),
  );

  static Widget _salaryButtons(
    BuildContext context, {
    required bool existing,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CajuiButton(
        label: 'Salvar',
        expand: true,
        onPressed: DemoNav.pop(context),
      ),
      if (existing) ...[
        const SizedBox(height: CajuiSpacing.sm),
        CajuiButton(
          label: 'Tirar este salário',
          variant: CajuiButtonVariant.ghost,
          expand: true,
          onPressed: DemoNav.pop(context),
        ),
      ],
    ],
  );

  /// O "Guardar" do pé, que fecha a tela como no app.
  static Widget _keep(BuildContext context) => CajuiButton(
    label: 'Guardar',
    expand: true,
    onPressed: DemoNav.pop(context),
  );

  static ScreenVariant _voucherAmount() => ScreenVariant(
    label: 'Vale do mês',
    note:
        'O vale é outra moeda (RN-111): paga o mercado até o que entra por '
        'mês e nunca se soma ao dinheiro.',
    builder: (context) {
      final theme = CajuiTheme.of(context);
      return CajuiScreen(
        title: 'Vale alimentação',
        onBack: DemoNav.pop(context),
        footer: _keep(context),
        children: [
          Text(
            'O vale não é dinheiro: só compra comida. Ele paga o mercado '
            'até o que entra por mês.',
            style: theme.typography.body.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          _gap,
          const CajuiAmountField(
            label: 'Quanto entra por mês',
            initialCents: 60000,
            onChanged: _typed,
          ),
        ],
      );
    },
  );
}
