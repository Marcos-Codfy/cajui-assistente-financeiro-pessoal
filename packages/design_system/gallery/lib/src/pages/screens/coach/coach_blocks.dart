import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// Os blocos do acompanhamento, na ordem do app: o relatório, as metas e as
/// anotações da Juju. Todos os números são inventados.
abstract final class CoachBlocks {
  static const _gap = SizedBox(height: CajuiSpacing.lg);

  static String _brl(int cents) => BrlFormatter.format(cents);

  /// A próxima atitude, no Painel e no relatório.
  static Widget nextStep() => Builder(
    builder: (context) => CajuiNotice(
      intent: CajuiNoticeIntent.info,
      what: 'Pagar Internet, ${_brl(9990)}.',
      meaning: 'Venceu em 15 de out.',
      primaryAction: CajuiNoticeAction(
        label: 'Ver as contas',
        onPressed: DemoNav.to(context, DemoRoute.money),
      ),
    ),
  );

  /// O relatório da semana; com [month], o do mês até hoje.
  static List<Widget> report({required bool month}) => [
    _periods(month: month),
    _gap,
    CajuiStatCard(
      label: 'Gastei, com o cartão',
      cents: month ? 148230 : 38740,
      large: true,
      caption: month
          ? '${_brl(9410)} a mais que nos mesmos dias do mês passado. Nesse '
                'ritmo, sobrariam ${_brl(41200)} na conta no fim do mês.'
          : '${_brl(5260)} a menos que nos sete dias anteriores.',
    ),
    _gap,
    nextStep(),
    const CajuiSectionTitle('Na conta'),
    _line('Entrou', null, month ? 420000 : 0),
    _line('Saiu', null, month ? 231900 : 30950),
    const CajuiSectionTitle('Onde gastei'),
    _line('Mercado', 'Antes: ${_brl(24000)}', month ? 71200 : 21350),
    _line('Delivery e lanches', 'Antes: ${_brl(12500)}', month ? 38700 : 9890),
    _line('Transporte', 'Antes: ${_brl(7500)}', month ? 38330 : 7500),
  ];

  static Widget _periods({required bool month}) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final (label, selected) in [
        ('Últimos 7 dias', !month),
        ('Este mês', month),
      ])
        CajuiChip(label: label, selected: selected, onSelected: (_) {}),
    ],
  );

  static Widget _line(String title, String? subtitle, int cents) =>
      CajuiListRow(
        title: title,
        subtitle: subtitle,
        trailing: CajuiAmountText(cents),
      );

  /// Duas metas: uma no caminho e uma alcançada.
  static List<Widget> goals() => [
    _goal(
      'Reserva de emergência',
      90000,
      0.3,
      'de ${_brl(300000)} · faltam ${_brl(210000)} · ${_brl(35000)} por mês '
          'até março de 2027',
    ),
    const SizedBox(height: CajuiSpacing.xl),
    _goal('Presente', 20000, 1, 'de ${_brl(20000)} · meta alcançada'),
  ];

  static Widget _goal(String name, int cents, double share, String caption) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CajuiStatCard(
            label: name,
            cents: cents,
            tone: share >= 1
                ? CajuiAmountTone.positive
                : CajuiAmountTone.neutral,
            caption: caption,
            meter: share,
            glowing: share >= 1,
          ),
          const SizedBox(height: CajuiSpacing.sm),
          Wrap(
            spacing: CajuiSpacing.sm,
            children: [
              _button('Guardar', CajuiButtonVariant.primary),
              _button('Tirar', CajuiButtonVariant.secondary),
              _button('Editar', CajuiButtonVariant.ghost),
            ],
          ),
        ],
      );

  /// Um combinado que chegou ao dia e uma lembrança.
  static List<Widget> notes() => [
    const CajuiSectionTitle('Combinados'),
    _note('No máximo dois pedidos de delivery', 'Hora de conferir', const [
      'Cumpri',
      'Não deu',
      'Apagar',
    ]),
    const CajuiSectionTitle('Lembranças'),
    _note('Recebo por quinzena', 'Ela leva isso em conta nas conversas', const [
      'Apagar',
    ]),
  ];

  static Widget _note(String text, String when, List<String> actions) =>
      CajuiCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CajuiListRow(title: text, subtitle: when),
            Wrap(
              spacing: CajuiSpacing.sm,
              children: [
                for (final label in actions)
                  _button(label, CajuiButtonVariant.ghost),
              ],
            ),
          ],
        ),
      );

  static Widget _button(String label, CajuiButtonVariant variant) =>
      CajuiButton(
        label: label,
        size: CajuiButtonSize.compact,
        variant: variant,
        onPressed: () {},
      );
}
