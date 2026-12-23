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

/// Tudo da voz da Juju num lugar só (BL-135): de quem é a voz (BL-144),
/// baixar, quando ela fala, o visual do orbe e apagar.
class JujuVoicePage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(jujuVoiceStatusProvider);
    return CajuiScreen(
      title: 'Voz da Juju',
      onBack: context.back,
      children: [
        const CajuiSectionTitle('De quem é a voz'),
        const JujuPersonaRows(),
        _state(context, ref, status),
      ],
    );
  }

  Widget _state(BuildContext context, WidgetRef ref, JujuVoiceStatus status) {
    final control = ref.read(jujuVoiceStatusProvider.notifier);
    return switch (status.state) {
      JujuVoiceState.unsupported => const SizedBox.shrink(),
      JujuVoiceState.absent || JujuVoiceState.failed => CajuiListRow(
        title: 'Baixar a voz',
        subtitle: _offer(status),
        semanticLabel: 'Voz da Juju, baixar',
        onPressed: control.install,
      ),
      JujuVoiceState.downloading => CajuiListRow(
        title: 'Baixando a voz',
        subtitle: '${status.progress}% pronto',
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CajuiSectionTitle('Na conversa'),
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
