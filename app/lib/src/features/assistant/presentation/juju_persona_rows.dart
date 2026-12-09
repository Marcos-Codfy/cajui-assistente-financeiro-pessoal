import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_personas.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:cajui/src/features/assistant/presentation/juju_persona_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// De quem é a voz da Juju (BL-144): uma linha por voz, com a marca na
/// que está em uso. Tocar troca na hora; a linha de baixo passa a falar da
/// voz escolhida — baixar, baixando ou pronta.
class JujuPersonaRows extends ConsumerWidget {
  /// Cria as linhas.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(jujuVoicePrefsProvider).persona;
    return Column(
      children: [
        for (final persona in ref.watch(jujuPersonasProvider))
          CajuiListRow(
            title: 'Voz: ${persona.label}',
            subtitle: persona.about,
            trailing: persona == current
                ? const CajuiIcon(CajuiIconData.check)
                : null,
            semanticLabel: persona == current
                ? 'Voz ${persona.label}, em uso'
                : 'Usar a voz ${persona.label}',
            onPressed: () => _choose(ref, persona),
          ),
      ],
    );
  }

  static void _choose(WidgetRef ref, JujuPersona persona) {
    ref.read(jujuVoicePrefsProvider.notifier).setPersona(persona);
    unawaited(ref.read(jujuVoiceStatusProvider.notifier).refresh());
  }
}
