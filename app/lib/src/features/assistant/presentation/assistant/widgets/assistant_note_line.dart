import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Uma linha discreta embaixo da resposta: que ela foi interrompida, ou qual
/// modelo respondeu.
class AssistantNoteLine extends StatelessWidget {
  /// Cria a linha com [text].
  const new(this.text, {super.key});

  /// O que ela diz.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Text(
        text,
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    );
  }
}
