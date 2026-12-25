import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_ear_status_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Como a Juju ouve: baixar, acompanhar e apagar o reconhecedor de fala do
/// Cajui. Onde ele não roda, nada aparece.
class JujuEarRows extends ConsumerWidget {
  /// Cria as linhas.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuEarStatusProvider);
    if (status.state == JujuVoiceState.unsupported) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CajuiSectionTitle('Como ela ouve'),
        _row(status, ref.read(jujuEarStatusProvider.notifier)),
      ],
    );
  }

  static Widget _row(JujuVoiceStatus status, JujuEarStatusController ear) =>
      switch (status.state) {
        JujuVoiceState.downloading => CajuiListRow(
          title: 'Baixando o reconhecedor de fala',
          subtitle: '${status.progress}% pronto. Deixe o app aberto.',
        ),
        JujuVoiceState.ready => CajuiListRow(
          title: 'Apagar o reconhecedor de fala',
          subtitle:
              'Está em uso, sem internet. Sem ele, quem ouve é o reconhecedor '
              'do celular.',
          semanticLabel: 'Apagar o reconhecedor de fala',
          onPressed: () => unawaited(ear.remove()),
        ),
        _ => CajuiListRow(
          title: 'Baixar o reconhecedor de fala',
          subtitle: _offer(status),
          semanticLabel: 'Reconhecedor de fala, baixar',
          onPressed: () => unawaited(ear.install()),
        ),
      };

  static String _offer(JujuVoiceStatus status) =>
      status.state == JujuVoiceState.failed
      ? 'O download não terminou. Confira a internet e se há 900 MB livres, e '
            'toque para tentar de novo.'
      : 'A Juju entende melhor e não depende do celular. Baixa uma vez, '
            '${status.megabytes} MB; prefira o Wi-Fi.';
}
