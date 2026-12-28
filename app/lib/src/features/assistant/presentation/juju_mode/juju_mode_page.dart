import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_state.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O modo da Juju (RN-1209): rápida, mais capaz, ou escolhida a cada
/// pergunta. Tocar já troca, e vale da próxima pergunta em diante.
class JujuModePage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jujuModeViewModelProvider);
    return CajuiScreen(
      title: 'Modo da Juju',
      onBack: context.back,
      children: switch (state) {
        JujuModeChoosing() => [
          for (final mode in state.options)
            _option(ref, mode, selected: mode == state.current),
          _hint(context),
        ],
      },
    );
  }

  static Widget _option(
    WidgetRef ref,
    JujuMode mode, {
    required bool selected,
  }) => CajuiListRow(
    title: mode.label,
    subtitle: mode.about,
    trailing: selected ? const CajuiIcon(CajuiIconData.check) : null,
    semanticLabel: selected ? '${mode.label}, em uso' : mode.label,
    onPressed: () => ref.read(jujuModeViewModelProvider.notifier).choose(mode),
  );

  static Widget _hint(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.lg),
      child: Text(
        'Também dá para trocar conversando: "usa o modo Pro".',
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    );
  }
}
