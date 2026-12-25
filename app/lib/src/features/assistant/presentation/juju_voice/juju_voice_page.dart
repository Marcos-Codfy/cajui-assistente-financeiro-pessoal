import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/juju_ear_rows.dart';
import 'package:cajui/src/features/assistant/presentation/juju_persona_rows.dart';
import 'package:cajui/src/features/assistant/presentation/juju_voice/juju_voice_page_state.dart';
import 'package:cajui/src/features/assistant/presentation/juju_voice/juju_voice_view_model.dart';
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
    final state = ref.watch(jujuVoicePageProvider);
    return CajuiScreen(
      title: 'Voz da Juju',
      onBack: context.back,
      children: [
        const CajuiSectionTitle('De quem é a voz'),
        const JujuPersonaRows(),
        _voice(context, ref, state),
        const JujuEarRows(),
      ],
    );
  }

  Widget _voice(BuildContext context, WidgetRef ref, JujuVoicePageState state) {
    final status = state.status;
    final model = ref.read(jujuVoicePageProvider.notifier);
    return switch (status.state) {
      JujuVoiceState.unsupported => const SizedBox.shrink(),
      JujuVoiceState.absent || JujuVoiceState.failed => CajuiListRow(
        title: 'Baixar a voz',
        subtitle: _offer(status),
        semanticLabel: 'Voz da Juju, baixar',
        onPressed: model.install,
      ),
      JujuVoiceState.downloading => CajuiListRow(
        title: 'Baixando a voz',
        subtitle: '${status.progress}% pronto',
      ),
      JujuVoiceState.ready => _ready(context, ref, state),
    };
  }

  static String _offer(JujuVoiceStatus status) =>
      status.state == JujuVoiceState.failed
      ? 'O download não terminou. Toque para tentar de novo.'
      : 'A Juju lê as respostas em voz alta, sem internet. Baixa uma vez, '
            '${status.megabytes} MB.';

  Widget _ready(
    BuildContext context,
    WidgetRef ref,
    JujuVoicePageState state,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const CajuiSectionTitle('Na conversa'),
      ..._choices(ref, state),
      _look(context, state),
      CajuiListRow(
        title: 'Apagar a voz',
        subtitle: 'Libera ${state.status.megabytes} MB; dá para baixar de novo',
        semanticLabel: 'Apagar a voz da Juju',
        onPressed: ref.read(jujuVoicePageProvider.notifier).remove,
      ),
    ],
  );

  /// O orbe só aparece com a voz baixada, então a escolha mora aqui.
  static Widget _look(BuildContext context, JujuVoicePageState state) =>
      CajuiListRow(
        title: 'Visual do orbe',
        subtitle: 'Na conversa por voz: ${state.orb.label}',
        trailing: const CajuiIcon(CajuiIconData.chevronRight),
        semanticLabel: 'Visual do orbe, abrir',
        onPressed: () => context
            .coordinator(assistantCoordinatorProvider)
            .openVoiceOrbLook(),
      );

  /// Falar sempre e interromper falando.
  List<Widget> _choices(WidgetRef ref, JujuVoicePageState state) {
    final model = ref.read(jujuVoicePageProvider.notifier);
    return [
      _switch(
        title: 'Juju fala sempre',
        subtitle:
            'Pergunta falada já volta falada. Ligue para ela falar também '
            'o que você digita.',
        value: state.speaksAlways,
        onChanged: model.speakAlways,
      ),
      _switch(
        title: 'Interromper falando',
        subtitle:
            'Na conversa por voz, fale por cima e ela para. Se ela se '
            'interromper sozinha, desligue.',
        value: state.canInterrupt,
        onChanged: model.allowInterrupting,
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
