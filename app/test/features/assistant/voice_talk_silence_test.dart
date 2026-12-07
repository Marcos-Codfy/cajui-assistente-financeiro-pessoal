import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// Revisão de 07/12/2026 · calar a Juju cala de verdade: o que ainda chega
/// da resposta calada não fala, e a pergunta seguinte não se perde.
void main() {
  late FakeEar ear;
  late FakeVoice voice;
  late ScriptedAssistant assistant;
  late ProviderContainer container;

  setUp(() async {
    ear = FakeEar();
    voice = FakeVoice();
    assistant = ScriptedAssistant(
      [
        const AssistantAnswered('Sobram dez reais. A luz vence amanhã.'),
        const AssistantAnswered('A luz vence amanhã.'),
      ],
      pieces: ['Sobram dez reais.'],
    );
    container = ProviderContainer(
      overrides: [
        ...testOverrides(assistant: assistant, journal: MemoryLedgerJournal()),
        voiceListenerProvider.overrideWithValue(ear),
        jujuVoiceProvider.overrideWithValue(voice),
      ],
    )..listen(voiceTalkProvider, (_, _) {});
    addTearDown(container.dispose);
    await container.read(jujuTalkProvider.notifier).refresh();
    await container.read(voiceTalkProvider.notifier).start();
  });

  VoiceTalkState state() => container.read(voiceTalkProvider);

  test(
    'interromper no meio: a resposta que chega depois não fala de novo',
    () async {
      assistant.hold();
      ear.say(const HeardFinal('Quanto sobra?'));
      await pumpEventQueue();
      expect(voice.spoken, ['Sobram dez reais.']);

      await container.read(voiceTalkProvider.notifier).interrupt();
      assistant.release();
      await pumpEventQueue();

      expect(voice.spoken, ['Sobram dez reais.'], reason: 'nada recomeça');
      expect(voice.appended, isEmpty);
      expect(state(), isA<VoiceTalkListening>());
    },
  );

  test('frase que chega depois de calar não abre outra fala', () async {
    final talk = container.read(jujuTalkProvider.notifier);
    final epoch = talk.epoch;

    await talk.stop();
    await talk.piece(0, 'Sobram dez reais.', byVoice: true, epoch: epoch);

    expect(voice.spoken, isEmpty);
  });

  test('a pergunta feita logo depois de interromper espera a anterior '
      'chegar, calada, e então vai', () async {
    assistant.hold();
    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();
    await container.read(voiceTalkProvider.notifier).interrupt();

    ear.say(const HeardFinal('E a luz?'));
    await pumpEventQueue();
    expect(state(), isA<VoiceTalkThinking>());
    expect(assistant.asked, ['Quanto sobra?'], reason: 'a anterior não voltou');

    assistant.release();
    await pumpEventQueue();

    expect(assistant.asked, ['Quanto sobra?', 'E a luz?']);
    expect(state().question, 'E a luz?');
  });

  test('pausar enquanto ela pensa: a resposta chega e não fala', () async {
    assistant.hold();
    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();
    final spokenBefore = List.of(voice.spoken);

    await container.read(voiceTalkProvider.notifier).pause();
    assistant.release();
    await pumpEventQueue();

    expect(voice.spoken, spokenBefore);
    expect(state(), isA<VoiceTalkPaused>());
  });
}
