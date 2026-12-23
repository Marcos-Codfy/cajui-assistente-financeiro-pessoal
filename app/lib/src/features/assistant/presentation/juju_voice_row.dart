import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A linha de Ajustes da voz da Juju: diz como ela está e abre a tela com
/// todas as escolhas. Onde não há voz, a linha não aparece.
class JujuVoiceRow extends ConsumerWidget {
  /// Cria a linha.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuVoiceStatusProvider);
    if (status.state == JujuVoiceState.unsupported) {
      return const SizedBox.shrink();
    }
    return CajuiListRow(
      title: 'Voz da Juju',
      subtitle: _subtitleOf(status),
      trailing: const CajuiIcon(CajuiIconData.chevronRight),
      semanticLabel: 'Voz da Juju, abrir',
      onPressed: () =>
          context.coordinator(assistantCoordinatorProvider).openJujuVoice(),
    );
  }

  static String _subtitleOf(JujuVoiceStatus status) => switch (status.state) {
    JujuVoiceState.unsupported => '',
    JujuVoiceState.absent => 'Baixe uma vez para ela falar as respostas',
    JujuVoiceState.failed => 'O download não terminou',
    JujuVoiceState.downloading => 'Baixando: ${status.progress}%',
    JujuVoiceState.ready => 'Quem fala, quando e o visual do orbe',
  };
}
