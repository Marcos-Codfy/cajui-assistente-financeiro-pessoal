import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_orb_look/voice_orb_look_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/mute_player.dart';
import '../../support/test_scope.dart';

/// O visual do orbe (07/12/2026): as Fitas de luz são o padrão, a escolha
/// vale de novo na abertura seguinte, e um nome que deixou de existir volta
/// ao padrão em vez de quebrar a tela.
void main() {
  late MemoryEventStore store;

  ProviderContainer open() {
    final container = ProviderContainer(
      overrides: [
        ...testOverrides(
          player: MutePlayer(),
          preferences: EventStorePreferences(store),
        ),
      ],
    )..listen(voiceOrbLookViewModelProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  VoiceOrbLookChoosing look(ProviderContainer container) =>
      container.read(voiceOrbLookViewModelProvider) as VoiceOrbLookChoosing;

  setUp(() => store = MemoryEventStore());

  test('quem nunca escolheu vê as Fitas de luz, primeiro da lista', () {
    final state = look(open());

    expect(state.current, CajuiVoiceOrbStyle.ribbons);
    expect(state.options.first, CajuiVoiceOrbStyle.ribbons);
    expect(state.options.toSet(), CajuiVoiceOrbStyle.values.toSet());
    expect(state.options, hasLength(CajuiVoiceOrbStyle.values.length));
  });

  test('escolher troca na hora e vale de novo na abertura seguinte', () async {
    final first = open();
    first
        .read(voiceOrbLookViewModelProvider.notifier)
        .choose(CajuiVoiceOrbStyle.everlasting);

    expect(look(first).current, CajuiVoiceOrbStyle.everlasting);
    expect(first.read(voiceOrbStyleProvider), CajuiVoiceOrbStyle.everlasting);
    await first.read(preferencesStoreProvider).update((saved) => saved);

    expect(open().read(voiceOrbStyleProvider), CajuiVoiceOrbStyle.everlasting);
  });

  test('um nome que deixou de existir volta ao padrão', () async {
    final first = open();
    await first
        .read(preferencesStoreProvider)
        .update((saved) => saved.copyWith(voiceOrbLook: 'gota-de-ouro'));

    expect(open().read(voiceOrbStyleProvider), CajuiVoiceOrbStyle.ribbons);
  });

  test('todo desenho tem nome e frase próprios para Ajustes', () {
    final labels = CajuiVoiceOrbStyle.values.map((style) => style.label);
    final abouts = CajuiVoiceOrbStyle.values.map((style) => style.about);

    expect(labels.toSet(), hasLength(CajuiVoiceOrbStyle.values.length));
    expect(abouts.toSet(), hasLength(CajuiVoiceOrbStyle.values.length));
    expect(CajuiVoiceOrbStyle.ribbons.label, 'Fitas de luz');
  });
}
