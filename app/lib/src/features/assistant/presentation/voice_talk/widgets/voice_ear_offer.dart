import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_ear_status_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Na conversa pausada, o caminho para quem não está sendo ouvido: baixar o
/// reconhecedor de fala do Cajui ali mesmo, e ver o andamento.
class VoiceEarOffer extends ConsumerWidget {
  /// Cria a oferta.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuEarStatusProvider);
    final label = switch (status.state) {
      JujuVoiceState.unsupported => null,
      JujuVoiceState.absent =>
        'Baixar o reconhecedor de fala (${status.megabytes} MB)',
      JujuVoiceState.failed => 'Tentar baixar de novo',
      JujuVoiceState.downloading => 'Baixando: ${status.progress}%',
      JujuVoiceState.ready => null,
    };
    if (label == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: CajuiSpacing.lg),
      child: CajuiButton(
        label: label,
        variant: CajuiButtonVariant.ghost,
        onPressed: status.state == JujuVoiceState.downloading
            ? null
            : () =>
                  unawaited(ref.read(jujuEarStatusProvider.notifier).install()),
      ),
    );
  }
}
