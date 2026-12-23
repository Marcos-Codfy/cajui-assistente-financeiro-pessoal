import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// "Desfazer" ao lado do que foi lançado: um toque, sem pergunta. Já
/// desfeito, a linha fica como registro do que aconteceu; se não deu, volta
/// a oferecer o Desfazer e diz por quê.
class AssistantUndoRow extends StatefulWidget {
  /// Cria a linha de [action].
  const new({required this.action, required this.onUndo, super.key});

  /// O que o assistente fez.
  final AssistantActionDone action;

  /// Desfaz; devolve `false` quando nada foi desfeito.
  final Future<bool> Function(AssistantActionDone action) onUndo;

  @override
  State<AssistantUndoRow> createState() => _AssistantUndoRowState();
}

class _AssistantUndoRowState extends State<AssistantUndoRow> {
  bool _undone = false;
  bool _failed = false;

  Future<void> _undo() async {
    // A folha: desfeito a pedido de quem usa (escolha 4 do dono).
    CajuiFeedbackScope.of(context).undone();
    setState(() {
      _undone = true;
      _failed = false;
    });
    final done = await widget.onUndo(widget.action);
    if (done || !mounted) return;
    setState(() {
      _undone = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(context),
        if (_failed) CajuiNotice(what: ErrorTexts.of(ErrorCode.net01).message),
      ],
    ),
  );

  Widget _row(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final action = widget.action;
    return Row(
      children: [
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
          label: _undone ? 'Desfeito' : 'Desfazer',
          variant: CajuiButtonVariant.ghost,
          size: CajuiButtonSize.compact,
          // Mudo: o toque abafaria a folha.
          silent: true,
          onPressed: _undone ? null : _undo,
        ),
      ],
    );
  }
}
