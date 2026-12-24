import 'package:design_system/design_system.dart';
import 'package:gallery/src/pages/screens/month/history_view.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O "Mês a mês": o saldo de cada mês, o que mudou de um para o outro e a
/// barra de cada um no gráfico.
abstract final class HistoryVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [_history(), _empty()];

  static const List<HistoryMonth> _months = [
    (
      name: 'outubro de 2026',
      cameIn: 420000,
      wentOut: 212300,
      owed: 0,
      reason: null,
    ),
    (
      name: 'setembro de 2026',
      cameIn: 420000,
      wentOut: 445300,
      owed: 21200,
      reason: r'Dia a dia: R$ 512,00 a mais.',
    ),
    (
      name: 'agosto de 2026',
      cameIn: 420000,
      wentOut: 398000,
      owed: 0,
      reason: null,
    ),
  ];

  static const _title = 'Mês a mês';
  static const _goal = 'Meta: três meses seguidos no positivo';

  static ScreenVariant _history() => ScreenVariant(
    label: 'Mês a mês',
    note:
        'Tocar uma barra troca a frase embaixo: quanto o saldo subiu ou '
        'desceu e o que puxou a mudança. O mês corrente diz "até agora", '
        'porque ainda não fechou.',
    builder: (context) => CajuiScreen(
      title: _title,
      overline: _goal,
      onBack: DemoNav.pop(context),
      depth: true,
      cinematic: true,
      children: const [HistoryView(_months)],
    ),
  );

  static ScreenVariant _empty() => ScreenVariant(
    label: 'Ainda não há meses',
    note:
        'Sem nada lançado não há mês a mostrar, e o vazio diz quando ele '
        'aparece.',
    builder: (context) => CajuiScreen(
      title: _title,
      overline: _goal,
      onBack: DemoNav.pop(context),
      children: const [
        CajuiEmptyState(
          title: 'Ainda não há meses',
          message:
              'Assim que houver um lançamento ou uma entrada, cada mês '
              'aparece aqui com o que entrou, o que saiu e o saldo.',
        ),
      ],
    ),
  );
}
