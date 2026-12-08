import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/juju_persona_rows.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A linha de Ajustes da voz da Juju (BL-135): baixar a voz uma vez, ligar
/// a leitura das respostas em voz alta, escolher o visual do orbe da
/// conversa por voz, escolher de quem é a voz (BL-144) e apagar a voz
/// quando não quiser mais. Fica num arquivo só dela, como a das notificações.
class JujuVoiceRow extends ConsumerWidget {
  /// Cria a linha.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuVoiceStatusProvider);
    if (status.state == JujuVoiceState.unsupported) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [const JujuPersonaRows(), _state(context, ref, status)],
    );
  }

  Widget _state(BuildContext context, WidgetRef ref, JujuVoiceStatus status) {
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
      JujuVoiceState.ready => _ready(context, ref, status),
    };
  }

  static String _offer(JujuVoiceStatus status) =>
      status.state == JujuVoiceState.failed
      ? 'O download não terminou. Toque para tentar de novo.'
      : 'A Juju lê as respostas em voz alta, sem internet. Baixa uma vez, '
            '${status.megabytes} MB.';

  Widget _ready(BuildContext context, WidgetRef ref, JujuVoiceStatus status) =>
      Column(
        children: [
          ..._choices(ref),
          _look(context, ref),
          CajuiListRow(
            title: 'Apagar a voz',
            subtitle: 'Libera ${status.megabytes} MB; dá para baixar de novo',
            semanticLabel: 'Apagar a voz da Juju',
            onPressed: ref.read(jujuVoiceStatusProvider.notifier).remove,
          ),
        ],
      );

  /// O orbe só aparece com a voz baixada, então a escolha mora aqui.
  static Widget _look(BuildContext context, WidgetRef ref) => CajuiListRow(
    title: 'Visual do orbe',
    subtitle: 'Na conversa por voz: ${ref.watch(voiceOrbStyleProvider).label}',
    trailing: const CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: 'Visual do orbe, abrir',
    onPressed: () =>
        context.coordinator(assistantCoordinatorProvider).openVoiceOrbLook(),
  );

  /// Falar sempre, interromper falando e voz mais rápida.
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
        title: 'Interromper falando',
        subtitle:
            'Na conversa por voz, fale por cima e ela para. Se ela se '
            'interromper sozinha, desligue.',
        value: prefs.bargeIn,
        onChanged: (on) => control.setBargeIn(enabled: on),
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
