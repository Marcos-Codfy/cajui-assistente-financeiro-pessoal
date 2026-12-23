import 'package:cajui/src/core/format/date_labels.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Quanto das próximas faturas já está comprometido, mês a mês.
class CommitmentChart extends StatefulWidget {
  /// Cria o gráfico de [months].
  const new(this.months, {super.key});

  /// As próximas faturas, em ordem.
  final List<CardCommitment> months;

  @override
  State<CommitmentChart> createState() => _CommitmentChartState();
}

class _CommitmentChartState extends State<CommitmentChart> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) => CajuiBarChart(
    semanticLabel: 'O que já está comprometido nas próximas faturas',
    selected: _selected,
    onSelected: (index) => setState(() => _selected = index),
    bars: [
      for (final month in widget.months)
        CajuiChartBar(
          label: DateLabels.shortMonth(month.month),
          title: DateLabels.month(month.month),
          cents: month.total.cents,
          note: _noteOf(month),
        ),
    ],
  );

  static String _noteOf(CardCommitment month) =>
      switch ((month.installments.isPositive, month.recurring.isPositive)) {
        (true, true) => 'Parcelas e assinaturas',
        (true, false) => 'Parcelas',
        (false, true) => 'Assinaturas',
        (false, false) => 'Nada comprometido',
      };
}
