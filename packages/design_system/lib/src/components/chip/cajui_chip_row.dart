import 'package:design_system/src/components/chip/cajui_chip.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Escolha única em chips: como pagou, de onde veio, a base da porcentagem.
///
/// Todas as opções ficam à vista e quebram linha quando não cabem. É para até
/// umas seis; daí em diante, o `CajuiSelectField` ocupa menos tela.
class CajuiChipRow<T> extends StatelessWidget {
  /// Cria a escolha entre [options], com [selected] marcada.
  const new({
    required this.semanticLabel,
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// O que se escolhe, para o leitor de tela: "Como pagou".
  final String semanticLabel;

  /// As opções, na ordem da tela.
  final List<({T id, String label})> options;

  /// A opção marcada. Se não estiver na lista, nenhuma aparece marcada.
  final T selected;

  /// Avisa a opção tocada. Tocar a que já está marcada não avisa de novo.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: semanticLabel,
    child: Wrap(
      spacing: CajuiSpacing.sm,
      children: [
        for (final option in options)
          CajuiChip(
            key: ValueKey(option.id),
            label: option.label,
            selected: option.id == selected,
            exclusive: true,
            onSelected: (on) {
              if (on) onSelected(option.id);
            },
          ),
      ],
    ),
  );
}
