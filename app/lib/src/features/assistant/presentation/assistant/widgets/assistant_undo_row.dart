import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// "Desfazer" ao lado do que foi lançado: um toque, sem pergunta. Já
/// desfeito, a linha fica como registro do que aconteceu; se não deu, volta
/// a oferecer o Desfazer e diz por quê.
class AssistantUndoRow extends StatelessWidget {
  /// Cria a linha de [action].
  const new({
    required this.action,
    required this.isUndone,
    required this.hasFailed,
    required this.onUndo,
    super.key,
  });

  /// O que o assistente fez.
  final AssistantActionDone action;

  /// Se já foi desfeito.
  final bool isUndone;

  /// Se a última tentativa não deu.
  final bool hasFailed;

  /// Desfaz.
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(context),
        if (hasFailed)
          CajuiNotice(what: ErrorTexts.of(ErrorCode.net01).message),
      ],
    ),
  );

  Widget _row(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final color = isUndone
        ? theme.colors.text.muted
        : theme.colors.intent.positive;
    return Row(
      spacing: CajuiSpacing.sm,
      children: [
        CajuiIcon(
          isUndone ? CajuiIconData.minus : CajuiIconData.check,
          size: 18,
          color: color,
        ),
        Expanded(
          child: Text(
            // A anotação não tem valor.
            action.amountCents == 0
                ? action.label
                : '${action.label} · '
                      '${BrlFormatter.format(action.amountCents)}',
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
        ),
        CajuiButton(
          label: isUndone ? 'Desfeito' : 'Desfazer',
          variant: CajuiButtonVariant.ghost,
          size: CajuiButtonSize.compact,
          // Mudo: o toque abafaria a folha.
          silent: true,
          onPressed: isUndone ? null : onUndo,
        ),
      ],
    );
  }
}
