import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O que a Juju lançou, com o "Desfazer" ao lado. Desfeito, o botão vira
/// "Desfeito" e apaga: a linha fica como registro do que aconteceu.
class JujuUndoRow extends StatefulWidget {
  /// Cria a linha de [done], "Mercado · R$ 35,00".
  const new(this.done, {super.key});

  /// O que foi lançado.
  final String done;

  @override
  State<JujuUndoRow> createState() => _JujuUndoRowState();
}

class _JujuUndoRowState extends State<JujuUndoRow> {
  bool _undone = false;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.done,
              style: theme.typography.caption.copyWith(
                color: theme.colors.text.muted,
              ),
            ),
          ),
          CajuiButton(
            label: _undone ? 'Desfeito' : 'Desfazer',
            variant: CajuiButtonVariant.ghost,
            size: CajuiButtonSize.compact,
            onPressed: _undone ? null : () => setState(() => _undone = true),
          ),
        ],
      ),
    );
  }
}
