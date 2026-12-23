import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O que vale perguntar agora, a um toque.
class AssistantChips extends StatelessWidget {
  /// Mostra [suggestions]; o toque manda a escolhida para [onAsk].
  const new(this.suggestions, {required this.onAsk, super.key});

  /// As perguntas sugeridas.
  final List<String> suggestions;

  /// Chamado com a pergunta tocada.
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final suggestion in suggestions)
        CajuiChip(
          label: suggestion,
          selected: false,
          onSelected: (_) => onAsk(suggestion),
        ),
    ],
  );
}
