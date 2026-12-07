import 'package:cajui/src/features/assistant/application/voice_orb_look.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_state.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O desenho do orbe em uso: o escolhido, ou o padrão para quem nunca
/// escolheu ou guardou um nome que deixou de existir. A tela de conversa
/// por voz e a do visual leem daqui.
final voiceOrbStyleProvider = Provider<CajuiVoiceOrbStyle>((ref) {
  final name = ref.watch(voiceOrbLookProvider);
  return CajuiVoiceOrbStyle.values.asNameMap()[name] ??
      CajuiVoiceOrbStyle.standard;
});

/// O ViewModel do visual do orbe (07/12/2026): mostra o desenho em uso e
/// grava a troca.
class VoiceOrbLookViewModel extends Notifier<VoiceOrbLookState> {
  @override
  VoiceOrbLookState build() => VoiceOrbLookChoosing(
    current: ref.watch(voiceOrbStyleProvider),
    options: _ordered,
  );

  /// O padrão primeiro, os outros na ordem do design system.
  static final List<CajuiVoiceOrbStyle> _ordered = [
    CajuiVoiceOrbStyle.standard,
    ...CajuiVoiceOrbStyle.values.where(
      (style) => style != CajuiVoiceOrbStyle.standard,
    ),
  ];

  /// A pessoa escolheu [style].
  void choose(CajuiVoiceOrbStyle style) =>
      ref.read(voiceOrbLookProvider.notifier).choose(style.name);
}

/// O ViewModel do visual do orbe.
final NotifierProvider<VoiceOrbLookViewModel, VoiceOrbLookState>
voiceOrbLookViewModelProvider = NotifierProvider.autoDispose(
  VoiceOrbLookViewModel.new,
);
