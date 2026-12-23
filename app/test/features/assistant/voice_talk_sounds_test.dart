import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/home_navigation.dart';
import '../../support/mute_player.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// BL-140 · os sons da conversa por voz, com o app inteiro na tela.
void main() {
  late FakeEar ear;
  late FakeVoice voice;
  late ScriptedAssistant assistant;

  setUp(() {
    ear = FakeEar();
    voice = FakeVoice();
    assistant = ScriptedAssistant([
      const AssistantAnswered(r'Sobram R$ 10,00.'),
    ]);
  });

  testWidgets('BL-140 · dois pops por vez: quando o microfone abre e quando '
      'a pergunta é ouvida; quando ela começa a falar, nenhum', (tester) async {
    final player = MutePlayer();
    final preferences = EventStorePreferences(MemoryEventStore());
    await preferences.update((saved) => saved.copyWith(soundEnabled: true));
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            assistant: assistant,
            player: player,
            preferences: preferences,
          ),
          voiceListenerProvider.overrideWithValue(ear),
          jujuVoiceProvider.overrideWithValue(voice),
        ],
        child: const CajuiApp(),
      ),
    );
    await settleAfterTap(tester);
    player.played.clear();

    // O toque no botão tem o som dele; aqui contam só os pops da conversa.
    List<CajuiSound> pops() => [
      for (final sound in player.played)
        if (sound == CajuiSound.card) sound,
    ];
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settleAfterTap(tester);
    expect(pops(), hasLength(1), reason: 'microfone abriu');

    // A resposta fica presa: o pop de "entendi" tem de vir antes dela.
    assistant.hold();
    ear.say(const HeardFinal('Quanto sobra?'));
    await settleAfterTap(tester);
    // Com a resposta demorando, ela só reage, e a reação não toca nada.
    expect(voice.spoken, ['Deixa eu ver.']);
    expect(pops(), hasLength(2), reason: 'ouviu a pergunta');

    assistant.release();
    await settleAfterTap(tester);
    expect(voice.appended, isNotEmpty, reason: 'ela falou a resposta');
    expect(
      pops(),
      hasLength(2),
      reason: 'ouviu a pergunta; começar a falar não toca nada',
    );

    voice.finish();
    await settleAfterTap(tester);
    expect(pops(), hasLength(3), reason: 'o microfone abriu de novo');
  });
}
