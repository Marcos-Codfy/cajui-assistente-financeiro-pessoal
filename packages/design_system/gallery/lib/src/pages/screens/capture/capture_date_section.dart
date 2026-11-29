import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// "Quando foi", como o app a desenha: hoje, ontem e "Outro dia", que passa
/// a mostrar o dia escolhido quando não é nenhum dos dois.
class CaptureDateSection extends StatelessWidget {
  /// Cria a seção; com [otherDay], o terceiro chip sai marcado com ele.
  const new({this.otherDay, this.yesterday = false, super.key});

  /// O dia escolhido, quando não é hoje nem ontem.
  final String? otherDay;

  /// Se o dia escolhido é ontem.
  final bool yesterday;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final other = otherDay;
    final today = other == null && !yesterday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quando foi',
          style: theme.typography.label.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
        const SizedBox(height: CajuiSpacing.sm),
        Wrap(
          spacing: CajuiSpacing.sm,
          runSpacing: CajuiSpacing.sm,
          children: [
            for (final (label, selected) in [
              ('Hoje', today),
              ('Ontem', yesterday && other == null),
              (other ?? 'Outro dia', other != null),
            ])
              CajuiChip(label: label, selected: selected, onSelected: (_) {}),
          ],
        ),
      ],
    );
  }
}
