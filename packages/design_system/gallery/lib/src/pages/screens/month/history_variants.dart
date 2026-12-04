import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/screen_variant.dart';

/// O "Mês a mês": cada mês com o que entrou, saiu e sobrou, e a barra de
/// cada um no gráfico.
///
/// A meta escrita no alto é a do dono: sobrar dinheiro três meses seguidos.
abstract final class HistoryVariants {
  /// Os estados, na ordem do seletor.
  static List<ScreenVariant> all() => [_history(), _empty()];

  /// Mês, o que entrou, o que saiu, o que ainda deve.
  static const List<(String, int, int, int)> _months = [
    ('outubro de 2026', 420000, 327600, 0),
    ('setembro de 2026', 420000, 445300, 21200),
    ('agosto de 2026', 420000, 398000, 0),
  ];

  static const _title = 'Mês a mês';
  static const _goal = 'Meta: sobrar dinheiro três meses seguidos';

  static ScreenVariant _history() => ScreenVariant(
    label: 'Mês a mês',
    note:
        'A barra para baixo é o mês que faltou, sem vermelho de alarme: a '
        'falta tem a mesma cor dos números do app. O mês corrente diz '
        '"até agora", porque ainda não fechou.',
    builder: (context) => CajuiScreen(
      title: _title,
      overline: _goal,
      onBack: DemoNav.pop(context),
      depth: true,
      cinematic: true,
      children: [
        _chart(),
        const SizedBox(height: CajuiSpacing.xl),
        for (final (index, month) in _months.indexed)
          _row(month, current: index == 0),
      ],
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
              'aparece aqui com o que entrou, saiu e sobrou.',
        ),
      ],
    ),
  );

  static Widget _chart() => CajuiBarChart(
    semanticLabel: 'Mês a mês: o que sobrou ou faltou',
    bars: [
      for (final (month, cameIn, wentOut, _) in _months.reversed)
        CajuiChartBar(
          label: month.substring(0, 3),
          title: month,
          cents: cameIn - wentOut,
          note: switch (cameIn - wentOut) {
            > 0 => 'Sobrou',
            < 0 => 'Faltou',
            _ => 'Fechou no zero',
          },
        ),
    ],
  );

  static Widget _row((String, int, int, int) month, {required bool current}) {
    final (label, cameIn, wentOut, owed) = month;
    final left = cameIn - wentOut;
    final debt = owed > 0 ? ' · devo ${BrlFormatter.format(owed)}' : '';
    return CajuiListRow(
      title: current ? '$label · até agora' : label,
      subtitle:
          'Entrou ${BrlFormatter.format(cameIn)} · saiu '
          '${BrlFormatter.format(wentOut)}$debt',
      trailing: CajuiAmountText(
        left.abs(),
        tone: left < 0 ? CajuiAmountTone.shortfall : CajuiAmountTone.positive,
      ),
    );
  }
}
