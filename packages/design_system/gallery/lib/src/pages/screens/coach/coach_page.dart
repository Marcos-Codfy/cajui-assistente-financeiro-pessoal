import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/coach/coach_blocks.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_state_page.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O acompanhamento, nos estados que o app mostra: o relatório, as metas e
/// o que a Juju anotou.
class CoachPage extends StatelessWidget {
  /// Cria a página, aberta no estado [initialIndex].
  const new({this.initialIndex = 0, super.key});

  /// O estado aberto ao entrar.
  final int initialIndex;

  /// O nome da página no menu.
  static const title = 'Acompanhamento';

  /// O papel das telas no app.
  static const lead =
      'O que mudou nos últimos dias, quanto falta para cada meta e o que '
      'a Juju anotou das conversas, com o botão de apagar.';

  @override
  Widget build(BuildContext context) => ScreenStatePage(
    title: title,
    lead: lead,
    variants: variants(),
    initialIndex: initialIndex,
  );

  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> variants() => [
    _screen(
      'Relatório da semana',
      'RN-1152: os últimos sete dias comparados com os sete anteriores.',
      'Relatório',
      CoachBlocks.report(month: false),
    ),
    _screen(
      'Relatório do mês',
      'RN-1154: o mês até hoje contra os mesmos dias do mês passado, com o '
          'ritmo dito como estimativa.',
      'Relatório',
      CoachBlocks.report(month: true),
    ),
    _screen(
      'Metas',
      'RN-1142: quanto falta e quanto guardar por mês. Guardar tira do '
          'saldo; tirar devolve.',
      'Metas',
      CoachBlocks.goals(),
    ),
    _noGoals(),
    _screen(
      'O que a Juju sabe',
      'RN-1150: tudo o que ela anota aparece aqui, e daqui se apaga.',
      'O que a Juju sabe',
      CoachBlocks.notes(),
    ),
  ];

  static ScreenVariant _noGoals() => _screen(
    'Sem metas',
    'O convite para criar a primeira.',
    'Metas',
    [
      CajuiEmptyState(
        title: 'Nenhuma meta ainda',
        message:
            'Uma reserva, uma viagem, quitar algo à vista. Diga quanto quer '
            'juntar, e o Cajuí mostra quanto guardar por mês.',
        action: CajuiNoticeAction(label: 'Criar a primeira', onPressed: () {}),
      ),
    ],
  );

  static ScreenVariant _screen(
    String label,
    String note,
    String heading,
    List<Widget> children,
  ) => ScreenVariant(
    label: label,
    note: note,
    builder: (context) => CajuiScreen(
      title: heading,
      onBack: DemoNav.pop(context),
      children: children,
    ),
  );
}
