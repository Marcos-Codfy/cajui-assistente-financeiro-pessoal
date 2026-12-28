import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_state.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qual modelo responde nesta conversa (RN-1209), num painel por cima dela.
/// Tocar escolhe e fecha, e vale da próxima pergunta em diante.
class JujuModeSheet extends ConsumerWidget {
  /// Cria o painel da conversa [channel].
  const new(this.channel, {super.key});

  /// De qual conversa.
  final JujuChannel channel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jujuModeViewModelProvider(channel));
    return CajuiSheet(
      title: channel.title,
      children: switch (state) {
        JujuModeChoosing() => [
          for (final mode in state.options) _option(context, ref, state, mode),
          _hint(context),
        ],
      },
    );
  }

  Widget _option(
    BuildContext context,
    WidgetRef ref,
    JujuModeChoosing state,
    JujuMode mode,
  ) {
    final selected = mode == state.current;
    final name = mode == state.standard ? '${mode.label} · padrão' : mode.label;
    return CajuiListRow(
      title: name,
      subtitle: mode.about,
      trailing: selected ? const CajuiIcon(CajuiIconData.check) : null,
      semanticLabel: selected ? '$name, em uso' : name,
      onPressed: () {
        ref.read(jujuModeViewModelProvider(channel).notifier).choose(mode);
        context.back();
      },
    );
  }

  Widget _hint(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.lg),
      child: Text(
        channel.hint,
        style: theme.typography.caption.copyWith(
          color: theme.colors.text.muted,
        ),
      ),
    );
  }
}
