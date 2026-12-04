import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/month/month_group.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// "Para onde foi", como no Meu mês do app: uma fatia por grupo do que sai,
/// na cor do grupo. Tocar a fatia mostra as categorias dela.
class MonthRing extends StatefulWidget {
  /// Cria o anel do mês [sample].
  const new(this.sample, {super.key});

  /// O mês.
  final MonthSample sample;

  @override
  State<MonthRing> createState() => _MonthRingState();
}

class _MonthRingState extends State<MonthRing> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final sample = widget.sample;
    final colors = CajuiTheme.of(context).colors;
    final chosen = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CajuiSectionTitle('Para onde foi'),
        CajuiRingChart(
          slices: [
            for (final group in MonthGroup.values)
              CajuiRingSlice(
                label: group.slice,
                cents: sample.totalOf(group),
                color: group.colorIn(colors),
              ),
          ],
          total: sample.totalOut,
          centerLabel: 'Sai no mês',
          selected: chosen,
          onSelected: (index) =>
              setState(() => _selected = index == chosen ? null : index),
        ),
        if (chosen != null) ..._items(MonthGroup.values[chosen]),
      ],
    );
  }

  /// As categorias do grupo escolhido. No app, cada uma abre os
  /// lançamentos dela no mês.
  List<Widget> _items(MonthGroup group) => [
    const SizedBox(height: CajuiSpacing.md),
    for (final item in widget.sample.items[group] ?? const <MonthItem>[])
      if (MonthSample.counted(item) > 0)
        CajuiListRow(
          title: item.name,
          trailing: CajuiAmountText(MonthSample.counted(item)),
          semanticLabel: '${item.name}, ver os lançamentos',
          onPressed: DemoNav.to(context, DemoRoute.entries),
        ),
  ];
}
