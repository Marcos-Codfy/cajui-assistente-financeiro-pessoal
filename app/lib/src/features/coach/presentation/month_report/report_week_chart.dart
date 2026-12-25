import 'package:cajui/src/features/coach/application/report_words.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O gasto de cada semana do mês; um toque diz o valor por extenso.
class ReportWeekChart extends StatefulWidget {
  /// Cria o gráfico de [weeks].
  const new(this.weeks, {super.key});

  /// As semanas, na ordem.
  final List<WeekSpending> weeks;

  @override
  State<ReportWeekChart> createState() => _ReportWeekChartState();
}

class _ReportWeekChartState extends State<ReportWeekChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) => CajuiCard(
    padding: const EdgeInsets.all(CajuiSpacing.lg),
    child: CajuiBarChart(
      semanticLabel: 'Quanto se gastou em cada semana',
      selected: _selected,
      onSelected: (index) => setState(() => _selected = index),
      bars: [
        for (final week in widget.weeks)
          CajuiChartBar(
            label: '${week.days.start.day}-${week.days.end.day}',
            title: ReportWords.daysOf(week),
            cents: week.spent.cents,
            note: 'Gasto',
          ),
      ],
    ),
  );
}
