import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:flutter/services.dart';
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

  testWidgets('a troca de vez só vibra: nenhum som quando o microfone abre, '
      'quando a pergunta é ouvida nem quando ela fala', (tester) async {
    final vibrations = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          vibrations.add(call.arguments);
        }
        return null;
      },
    );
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

    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settleAfterTap(tester);
    // O toque no botão tem o som dele; daqui em diante é a conversa.
    player.played.clear();
    vibrations.clear();

    ear.say(const HeardFinal('Quanto sobra?'));
    await settleAfterTap(tester);
    expect(voice.spoken, isNotEmpty, reason: 'ela falou a resposta');
    expect(vibrations, hasLength(1), reason: 'ouviu a pergunta');

    voice.finish();
    await settleAfterTap(tester);
    expect(vibrations, hasLength(2), reason: 'o microfone abriu de novo');
    expect(player.played, isEmpty);
  });
}
