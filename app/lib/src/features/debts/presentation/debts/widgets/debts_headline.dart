import 'package:cajui/src/core/format/date_labels.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O alto da tela: quando a última dívida acaba e quanto falta até lá.
class DebtsHeadline extends StatelessWidget {
  /// Cria o destaque de [overview].
  const new(this.overview, {super.key});

  /// As dívidas.
  final DebtsOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final (label, headline) = _words;
    return CajuiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.typography.label.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          const SizedBox(height: CajuiSpacing.xs),
          Text(
            headline,
            style: theme.typography.title.copyWith(
              color: theme.colors.intent.positive,
            ),
          ),
          if (overview.left.isPositive) ...[
            const SizedBox(height: CajuiSpacing.xs),
            Text(
              'Faltam ${BrlFormatter.format(overview.left.cents)}',
              style: theme.typography.label.copyWith(
                color: theme.colors.text.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  (String, String) get _words {
    final end = overview.freeIn;
    if (end != null) return ('Livre das dívidas em', DateLabels.month(end));
    if (overview.left.isPositive) {
      return ('Livre das dívidas', 'quando todas tiverem parcela');
    }
    return ('Suas dívidas', 'Tudo quitado');
  }
}
