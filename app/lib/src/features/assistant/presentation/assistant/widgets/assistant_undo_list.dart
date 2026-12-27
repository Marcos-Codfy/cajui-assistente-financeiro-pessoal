import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_undo_row.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O que uma resposta gravou, cada coisa com o próprio Desfazer; com mais de
/// uma, também o "Desfazer tudo" (RN-1204).
class AssistantUndoList extends StatefulWidget {
  /// Cria a lista de [actions].
  const new({required this.actions, required this.onUndo, super.key});

  /// O que dá para desfazer.
  final List<AssistantActionDone> actions;

  /// Desfaz uma ação; devolve `false` quando nada foi desfeito.
  final Future<bool> Function(AssistantActionDone action) onUndo;

  @override
  State<AssistantUndoList> createState() => _AssistantUndoListState();
}

class _AssistantUndoListState extends State<AssistantUndoList> {
  final _undone = <String>{};
  final _failed = <String>{};

  List<AssistantActionDone> get _left => [
    for (final action in widget.actions)
      if (!_undone.contains(action.id)) action,
  ];

  /// Desfaz [actions], da última para a primeira: a parcela sai antes do
  /// cartão em que ela está.
  Future<void> _undo(List<AssistantActionDone> actions) async {
    // A folha: desfeito a pedido de quem usa (escolha 4 do dono).
    CajuiFeedbackScope.of(context).undone();
    final ids = {for (final action in actions) action.id};
    setState(() {
      _undone.addAll(ids);
      _failed.removeAll(ids);
    });
    for (final action in actions.reversed) {
      final done = await widget.onUndo(action);
      if (!mounted) return;
      if (done) continue;
      setState(() {
        _undone.remove(action.id);
        _failed.add(action.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, action) in widget.actions.indexed)
        CajuiEntrance(
          key: ValueKey(action.id),
          index: index,
          child: AssistantUndoRow(
            action: action,
            isUndone: _undone.contains(action.id),
            hasFailed: _failed.contains(action.id),
            onUndo: () => _undo([action]),
          ),
        ),
      if (_left.length > 1)
        Align(
          alignment: Alignment.centerRight,
          child: CajuiButton(
            label: 'Desfazer tudo',
            variant: CajuiButtonVariant.ghost,
            size: CajuiButtonSize.compact,
            silent: true,
            onPressed: () => _undo(_left),
          ),
        ),
    ],
  );
}
