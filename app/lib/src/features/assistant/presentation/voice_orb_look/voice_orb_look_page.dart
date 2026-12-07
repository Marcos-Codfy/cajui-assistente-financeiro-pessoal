import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O visual do orbe da conversa por voz (07/12/2026): a prévia viva do
/// desenho em uso e a lista dos cinco. Tocar num desenho já troca, e a
/// prévia mostra na hora; não há "salvar".
class VoiceOrbLookPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  /// O tamanho máximo da prévia.
  static const double previewSize = 260;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(voiceOrbLookViewModelProvider);
    return CajuiScreen(
      title: 'Visual do orbe',
      onBack: context.back,
      children: switch (state) {
        VoiceOrbLookChoosing() => [
          _preview(state.current),
          for (final style in state.options)
            _option(ref, style, selected: style == state.current),
        ],
      },
    );
  }

  /// O orbe falando sozinho sobre a noite da tela de conversa, para ver o
  /// desenho se mexer.
  static Widget _preview(CajuiVoiceOrbStyle style) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: previewSize),
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: CajuiDuskPalette.night,
            borderRadius: BorderRadius.all(CajuiRadius.xl),
          ),
          child: CajuiVoiceOrb(
            mood: CajuiVoiceMood.speaking,
            style: style,
            semanticLabel: 'Prévia do orbe: ${style.label}',
          ),
        ),
      ),
    ),
  );

  static Widget _option(
    WidgetRef ref,
    CajuiVoiceOrbStyle style, {
    required bool selected,
  }) => CajuiListRow(
    title: style.label,
    subtitle: style.about,
    trailing: selected ? const CajuiIcon(CajuiIconData.check) : null,
    semanticLabel: selected ? '${style.label}, em uso' : style.label,
    onPressed: () =>
        ref.read(voiceOrbLookViewModelProvider.notifier).choose(style),
  );
}
