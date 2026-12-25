import 'package:cajui/src/features/coach/application/report_words.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// As categorias do mês, cada uma com o risco de onde estava antes.
class ReportCategoryBars extends StatelessWidget {
  /// Cria as barras de [changes].
  const new(this.changes, {super.key});

  /// As categorias, da maior para a menor.
  final List<CategoryChange> changes;

  @override
  Widget build(BuildContext context) {
    final most = ReportWords.largestOf(changes);
    // Primeiro mês de uso: "sem gasto antes" em toda linha não diz nada.
    final hasBefore = changes.any((change) => change.before.isPositive);
    return CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final change in changes)
            CajuiVersusBar(
              label: change.name,
              cents: change.amount.cents,
              beforeCents: change.before.cents,
              max: most,
              note: hasBefore ? ReportWords.change(change) : null,
            ),
        ],
      ),
    );
  }
}
