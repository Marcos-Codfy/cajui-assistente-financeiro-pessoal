import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// A linha que fica quando a pessoa para a resposta no meio.
class JujuStopped extends StatelessWidget {
  /// Cria a linha.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Text(
        'Resposta interrompida',
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    );
  }
}
