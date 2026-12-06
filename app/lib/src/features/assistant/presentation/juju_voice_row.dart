import 'package:cajui/src/features/assistant/application/juju_speaks_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A linha de Ajustes da voz da Juju (BL-135): baixar a voz uma vez, ligar
/// a leitura das respostas em voz alta e apagar a voz quando não quiser
/// mais. Fica num arquivo só dela, como a das notificações.
class JujuVoiceRow extends ConsumerWidget {
  /// Cria a linha.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuVoiceStatusProvider);
    final control = ref.read(jujuVoiceStatusProvider.notifier);
    return switch (status.state) {
      JujuVoiceState.unsupported => const SizedBox.shrink(),
      JujuVoiceState.absent || JujuVoiceState.failed => CajuiListRow(
        title: 'Voz da Juju',
        subtitle: _offer(status),
        semanticLabel: 'Voz da Juju, baixar',
        onPressed: control.install,
      ),
      JujuVoiceState.downloading => CajuiListRow(
        title: 'Voz da Juju',
        subtitle: 'Baixando a voz: ${status.progress}%',
      ),
      JujuVoiceState.ready => _ready(ref, status),
    };
  }

  static String _offer(JujuVoiceStatus status) =>
      status.state == JujuVoiceState.failed
      ? 'O download não terminou. Toque para tentar de novo.'
      : 'A Juju lê as respostas em voz alta, sem internet. Baixa uma vez, '
            '${status.megabytes} MB.';

  Widget _ready(WidgetRef ref, JujuVoiceStatus status) {
    final speaks = ref.watch(jujuSpeaksProvider);
    return Column(
      children: [
        CajuiListRow(
          title: 'Juju fala as respostas',
          subtitle: 'Com a voz no aparelho, sem internet',
          trailing: CajuiSwitch(
            value: speaks,
            semanticLabel: 'Juju fala as respostas',
            onChanged: (enabled) =>
                ref.read(jujuSpeaksProvider.notifier).set(enabled: enabled),
          ),
        ),
        CajuiListRow(
          title: 'Apagar a voz',
          subtitle: 'Libera ${status.megabytes} MB; dá para baixar de novo',
          semanticLabel: 'Apagar a voz da Juju',
          onPressed: ref.read(jujuVoiceStatusProvider.notifier).remove,
        ),
      ],
    );
  }
}
