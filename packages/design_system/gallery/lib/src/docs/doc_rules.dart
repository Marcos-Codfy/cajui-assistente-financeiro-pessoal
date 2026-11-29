import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/docs/component_doc.dart';

/// Faça e evite, em pares: o certo à esquerda, o errado à direita; numa
/// tela estreita, um embaixo do outro. A marca é o ícone e a palavra, e não
/// só a cor — quem não distingue verde de vermelho lê igual.
class DocRules extends StatelessWidget {
  /// Cria os pares de [rules].
  const new({required this.rules, super.key});

  /// Os pares.
  final List<DocRule> rules;

  @override
  Widget build(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CajuiSpacing.lg,
      children: [
        for (final rule in rules)
          Wrap(
            spacing: CajuiSpacing.lg,
            runSpacing: CajuiSpacing.sm,
            children: [
              _side(
                context,
                'Faça',
                CajuiIconData.check,
                colors.intent.positive,
                rule.good,
              ),
              _side(
                context,
                'Evite',
                CajuiIconData.close,
                colors.intent.danger,
                rule.bad,
              ),
            ],
          ),
      ],
    );
  }

  /// O ícone e a palavra: "Faça" ou "Evite".
  static Widget _mark(
    CajuiThemeData theme,
    String label,
    CajuiIconData icon,
    Color tone,
  ) => Row(
    spacing: CajuiSpacing.xs,
    children: [
      CajuiIcon(icon, size: 18, color: tone),
      Text(label, style: theme.typography.label.copyWith(color: tone)),
    ],
  );

  static Widget _side(
    BuildContext context,
    String label,
    CajuiIconData icon,
    Color tone,
    String text,
  ) {
    final theme = CajuiTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: CajuiCard(
        sunken: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CajuiSpacing.sm,
          children: [
            _mark(theme, label, icon, tone),
            Text(
              text,
              style: theme.typography.body.copyWith(
                color: theme.colors.text.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
