import 'package:design_system/src/components/card/cajui_card.dart';
import 'package:design_system/src/components/chat/proposal_actions.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Vários cadastros num cartão só (25/12/2026): cada linha abre a própria
/// ficha, e os botões do pé valem para todos.
class CajuiBatchCard extends StatelessWidget {
  /// Cria o cartão com as linhas [children], quase sempre `CajuiBatchRow`.
  const new({
    required this.title,
    required this.children,
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.isBusy = false,
    this.isDestructive = false,
    super.key,
  });

  /// A frase do alto: "3 cadastros para guardar".
  final String title;

  /// As linhas, na ordem do pedido.
  final List<Widget> children;

  /// O botão que confirma todos: "Guardar tudo".
  final String confirmLabel;

  /// Confirma todos. Nulo enquanto falta um dado em algum.
  final VoidCallback? onConfirm;

  /// O botão que deixa todos para lá.
  final String cancelLabel;

  /// Deixa todos para lá.
  final VoidCallback? onCancel;

  /// Se a confirmação está a caminho.
  final bool isBusy;

  /// Se confirmar apaga algo.
  final bool isDestructive;

  @override
  Widget build(BuildContext context) => CajuiCard(
    padding: const EdgeInsets.all(CajuiSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            style: CajuiTheme.of(context).typography.bodyStrong,
          ),
        ),
        ...children,
        const SizedBox(height: CajuiSpacing.sm),
        ProposalActions(
          confirmLabel: confirmLabel,
          onConfirm: onConfirm,
          cancelLabel: cancelLabel,
          onCancel: onCancel,
          isBusy: isBusy,
          isDestructive: isDestructive,
        ),
      ],
    ),
  );
}
