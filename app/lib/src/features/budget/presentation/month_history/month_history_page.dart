import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_feedback_words.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_view_model.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Mês a mês", como a aba da planilha: o saldo de cada mês, o que mudou de
/// um para o outro e quantos seguidos fecharam no positivo.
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
    overline: 'Meta: três meses seguidos no positivo',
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
              'aparece aqui com o que entrou, o que saiu e o saldo.',
        ),
      ],
      final MonthHistoryReady ready => [
        if (ready.showsChart) ...[
          _chart(ready, ref.read(monthHistoryViewModelProvider.notifier)),
          const SizedBox(height: CajuiSpacing.lg),
        ],
        _feedback(ready),
        _streak(ready.streak),
        const CajuiSectionTitle('Todos os meses'),
        for (final record in ready.history)
          _row(record, current: record.month == ready.current),
      ],
    },
  );

  static Widget _chart(MonthHistoryReady state, MonthHistoryViewModel model) {
    final months = state.history.reversed.toList();
    return CajuiBarChart(
      semanticLabel: 'Mês a mês: o saldo de cada um',
      selected: months.indexWhere(
        (record) => record.month == state.selected.record.month,
      ),
      onSelected: (index) => model.choose(months[index].month),
      bars: [
        for (final record in months)
          CajuiChartBar(
            label: DateLabels.month(record.month).substring(0, 3),
            title: DateLabels.month(record.month),
            cents: record.leftOver.cents,
            note: record.leftOver.isNegative ? 'Saldo negativo' : 'Saldo',
          ),
      ],
    );
  }

  static Widget _feedback(MonthHistoryReady state) => CajuiNotice(
    intent: state.selected.record.leftOver.isNegative
        ? CajuiNoticeIntent.attention
        : CajuiNoticeIntent.info,
    what: MonthFeedbackWords.headline(state),
    meaning: [
      BalanceWords.flowOf(state.selected.record),
      ?MonthFeedbackWords.reason(state.selected),
    ].join('\n'),
  );

  static Widget _streak(int months) => CajuiListRow(
    leading: const CajuiIcon(CajuiIconData.check),
    title: MonthFeedbackWords.streak(months),
    subtitle: MonthFeedbackWords.goal(months),
  );

  static Widget _row(MonthRecord record, {required bool current}) {
    final left = record.leftOver;
    final label = DateLabels.month(record.month);
    final owed = record.stillOwed.isPositive
        ? ' · devo ${MoneyFormat.brl(record.stillOwed)}'
        : '';
    return CajuiListRow(
      title: current ? '$label · até agora' : label,
      subtitle: '${BalanceWords.flowOf(record)}$owed',
      trailing: CajuiAmountText(
        left.cents,
        tone: left.isNegative
            ? CajuiAmountTone.shortfall
            : CajuiAmountTone.positive,
      ),
    );
  }
}
