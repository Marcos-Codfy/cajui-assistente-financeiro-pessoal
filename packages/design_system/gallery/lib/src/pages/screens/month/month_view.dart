import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/month_blocks.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/month/month_spending.dart';
import 'package:gallery/src/pages/screens/month/month_statement.dart';

/// O conteúdo do Meu mês, em duas partes: "Para onde foi", que abre
/// primeiro, e "A conta".
class MonthView extends StatefulWidget {
  /// Cria a tela do mês [sample].
  const new(
    this.sample, {
    this.startsOnStatement = false,
    this.selected,
    super.key,
  });

  /// O mês.
  final MonthSample sample;

  /// Se abre direto na conta.
  final bool startsOnStatement;

  /// A fatia já aberta no anel.
  final MonthGroup? selected;

  @override
  State<MonthView> createState() => _MonthViewState();
}

class _MonthViewState extends State<MonthView> {
  late bool _statement = widget.startsOnStatement;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.lg,
    children: [
      CajuiChipRow<bool>(
        semanticLabel: 'Parte do mês',
        options: const [
          (id: false, label: 'Para onde foi'),
          (id: true, label: 'A conta'),
        ],
        selected: _statement,
        onSelected: (value) => setState(() => _statement = value),
      ),
      if (_statement) ...[
        MonthStatement(widget.sample),
        ...MonthBlocks.timeline(widget.sample),
        MonthBlocks.plan(widget.sample),
      ] else
        MonthSpending(widget.sample, selected: widget.selected),
    ],
  );
}
