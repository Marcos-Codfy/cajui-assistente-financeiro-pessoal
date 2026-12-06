import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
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

  Widget _ready(WidgetRef ref, JujuVoiceStatus status) => Column(
    children: [
      ..._choices(ref),
      CajuiListRow(
        title: 'Apagar a voz',
        subtitle: 'Libera ${status.megabytes} MB; dá para baixar de novo',
        semanticLabel: 'Apagar a voz da Juju',
        onPressed: ref.read(jujuVoiceStatusProvider.notifier).remove,
      ),
    ],
  );

  /// Falar sempre, conversa contínua e voz mais rápida.
  List<Widget> _choices(WidgetRef ref) {
    final prefs = ref.watch(jujuVoicePrefsProvider);
    final control = ref.read(jujuVoicePrefsProvider.notifier);
    return [
      _switch(
        title: 'Juju fala sempre',
        subtitle:
            'Pergunta falada já volta falada. Ligue para ela falar também '
            'o que você digita.',
        value: prefs.always,
        onChanged: (on) => control.setAlways(enabled: on),
      ),
      _switch(
        title: 'Conversa contínua',
        subtitle: 'Depois de responder, o microfone abre de novo',
        value: prefs.handsFree,
        onChanged: (on) => control.setHandsFree(enabled: on),
      ),
      _switch(
        title: 'Voz um pouco mais rápida',
        subtitle: 'Para quem já conhece as respostas',
        value: prefs.faster,
        onChanged: (on) => control.setFaster(enabled: on),
      ),
    ];
  }

  static Widget _switch({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => CajuiListRow(
    title: title,
    subtitle: subtitle,
    trailing: CajuiSwitch(
      value: value,
      semanticLabel: title,
      onChanged: onChanged,
    ),
  );
}
