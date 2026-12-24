import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Respostas prontas a um toque, embaixo da fala da Juju.
class AssistantQuickReplies extends StatelessWidget {
  /// Cria a fileira.
  const new(this.answers, {required this.onAnswer, super.key});

  /// O que cada botão mostra e o que ele diz por quem toca.
  final List<({String label, String says})> answers;

  /// Chamado com a frase escolhida.
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: CajuiSpacing.sm),
    child: Wrap(
      spacing: CajuiSpacing.sm,
      children: [
        for (final answer in answers)
          CajuiChip(
            label: answer.label,
            selected: false,
            onSelected: (_) => onAnswer(answer.says),
          ),
      ],
    ),
  );
}
