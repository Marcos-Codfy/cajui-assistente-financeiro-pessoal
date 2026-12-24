import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// Dois números lado a lado num cartão rebaixado: "A pagar agora" e "Já na
/// próxima". Com a letra grande, um fica embaixo do outro.
class NumberPair extends StatelessWidget {
  /// Cria o par, cada lado com o nome e o que o mostra.
  const new({required this.left, required this.right, super.key});

  /// O lado esquerdo.
  final (String, Widget) left;

  /// O lado direito.
  final (String, Widget) right;

  @override
  Widget build(BuildContext context) {
    final sides = [_side(context, left), _side(context, right)];
    return CajuiCard(
      sunken: true,
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: CajuiSpacing.md,
              children: sides,
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: CajuiSpacing.md,
              children: [for (final side in sides) Expanded(child: side)],
            ),
    );
  }

  static Widget _side(BuildContext context, (String, Widget) side) {
    final theme = CajuiTheme.of(context);
    final (label, value) = side;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.xs,
        children: [
          Text(
            label,
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          value,
        ],
      ),
    );
  }
}
