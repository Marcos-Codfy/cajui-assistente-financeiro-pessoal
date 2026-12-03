import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Mês a mês", como a aba da planilha: quanto entrou, quanto saiu, se
/// sobrou ou faltou e quanto ainda se devia, de cada mês.
///
/// Ninguém fecha o mês aqui. Os números são calculados dos mesmos fatos a
/// qualquer hora, e um lançamento atrasado corrige o mês dele sozinho
/// (RN-1040).
class MonthHistoryPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CajuiScreen(
    title: 'Mês a mês',
    overline: 'Meta: sobrar dinheiro três meses seguidos',
    onBack: context.back,
    // A rolagem em profundidade e a entrada de câmera (ADR-028).
    depth: true,
    cinematic: true,
    children: switch (ref.watch(monthHistoryViewModelProvider)) {
      MonthHistoryEmpty() => const [
        CajuiEmptyState(
          title: 'Ainda não há meses',
          message:
              'Assim que houver um lançamento ou uma entrada, cada mês '
              'aparece aqui com o que entrou, saiu e sobrou.',
        ),
      ],
      MonthHistoryReady(:final history, :final current, :final showsChart) => [
        if (showsChart) ...[
          _chart(history),
          const SizedBox(height: CajuiSpacing.xl),
        ],
        for (final record in history)
          _row(record, current: record.month == current),
      ],
    },
  );

  /// As barras do mês a mês, da mais antiga à mais nova, crescendo com mola
  /// (escolha 6 do dono). A palavra diz o sentido; a cor, não.
  static Widget _chart(List<MonthRecord> history) => CajuiBarChart(
    semanticLabel: 'Mês a mês: o que sobrou ou faltou',
    bars: [
      for (final record in history.reversed)
        CajuiChartBar(
          label: DateLabels.month(record.month).substring(0, 3),
          title: DateLabels.month(record.month),
          cents: record.leftOver.cents,
          note: switch (record.leftOver.cents) {
            > 0 => 'Sobrou',
            < 0 => 'Faltou',
            _ => 'Fechou no zero',
          },
        ),
    ],
  );

  static Widget _row(MonthRecord record, {required bool current}) {
    String brl(Money amount) => BrlFormatter.format(amount.cents);
    final left = record.leftOver;
    final label = DateLabels.month(record.month);
    final owed = record.stillOwed.isPositive
        ? ' · devo ${brl(record.stillOwed)}'
        : '';
    return CajuiListRow(
      title: current ? '$label · até agora' : label,
      subtitle:
          'Entrou ${brl(record.cameIn)} · saiu ${brl(record.wentOut)}$owed',
      trailing: CajuiAmountText(
        left.isNegative ? -left.cents : left.cents,
        tone: left.isNegative
            ? CajuiAmountTone.shortfall
            : CajuiAmountTone.positive,
      ),
    );
  }
}
