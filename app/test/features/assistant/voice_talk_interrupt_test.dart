import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/patient_ear.dart';
import 'package:cajui/src/features/assistant/application/thinking_filler.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// A conversa por voz sem espera morta: interromper enquanto ela pensa, a
/// reação curta quando a resposta demora, e o tropeço do reconhecedor.
void main() {
  late FakeEar ear;
  late FakeVoice voice;
  late ScriptedAssistant assistant;
  late ProviderContainer container;

  setUp(() async {
    ear = FakeEar();
    voice = FakeVoice();
    assistant = ScriptedAssistant(const [
      AssistantAnswered('Sobram dez reais.'),
      AssistantAnswered('A luz vence amanhã.'),
    ]);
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
  VoiceTalkViewModel talk() => container.read(voiceTalkProvider.notifier);
  AssistantTalking written() =>
      container.read(assistantProvider) as AssistantTalking;

  /// O tempo de a reação sair, com folga.
  Future<void> outOfPatience() => Future<void>.delayed(
    ThinkingFiller.patience + const Duration(milliseconds: 150),
  );

  Future<void> say(String question) async {
    ear.say(HeardFinal(question));
    await pumpEventQueue();
  }

  test('tocar enquanto ela pensa cancela o pedido e ouve; a resposta '
      'atrasada não fala nem entra na conversa', () async {
    assistant.hold();
    await say('Quanto sobra?');
    expect(state(), isA<VoiceTalkThinking>());

    await talk().interrupt();
    expect(state(), isA<VoiceTalkListening>());
    expect(assistant.cancels, 1);

    assistant.release();
    await pumpEventQueue();
    await outOfPatience();
    expect(voice.spoken, isEmpty);
    expect(written().lastReply, isA<AssistantStopped>());
  });

  test('tocar enquanto ouve esquece o que entendeu e ouve do '
      'começo', () async {
    ear.say(const HeardPartial('Quanto sobr'));
    await pumpEventQueue();

    await talk().interrupt();

    expect((state() as VoiceTalkListening).heard, isEmpty);
    expect(ear.listens, 2);
    expect(assistant.asked, isEmpty);
  });

  test('BL-141 · o aviso de fala por cima que chega fora da fala é '
      'ignorado', () async {
    ear.barge();
    await pumpEventQueue();
    expect(ear.listens, 1);

    assistant.hold();
    await say('Quanto sobra?');
    ear.barge();
    await pumpEventQueue();
    expect(state(), isA<VoiceTalkThinking>());
    assistant.release();
  });

  test('resposta que demora: ela diz que ouviu, e a resposta entra depois, '
      'na mesma fala, sem a reação ir para a conversa', () async {
    assistant.hold();
    await say('Quanto sobra?');
    await outOfPatience();
    expect(voice.spoken, ['Deixa eu ver.']);
    expect(voice.opened, isTrue);
    expect(state(), isA<VoiceTalkThinking>());

    assistant.release();
    await pumpEventQueue();

    expect(voice.spoken, hasLength(1), reason: 'a resposta não atropela');
    expect(voice.appended, ['Sobram dez reais.']);
    expect(voice.closes, 1);
    expect(state().reply, 'Sobram dez reais.');
    final reply = written().lastReply! as AssistantAnswered;
    expect(reply.text, 'Sobram dez reais.');

    // Na demora seguinte, a outra frase.
    voice.finish();
    await pumpEventQueue();
    assistant.hold();
    await say('E a luz?');
    await outOfPatience();
    expect(voice.spoken.last, 'Um instante.');
    assistant.release();
  });

  test('resposta rápida não ganha reação', () async {
    await say('Quanto sobra?');
    await outOfPatience();

    expect(voice.spoken, ['Sobram dez reais.']);
  });

  test('sem a voz no aparelho, não há reação', () async {
    voice.state = JujuVoiceState.absent;
    await container.read(jujuTalkProvider.notifier).refresh();
    assistant.hold();
    await say('Quanto sobra?');
    await outOfPatience();

    expect(voice.spoken, isEmpty);
    assistant.release();
  });

  test('o tropeço do reconhecedor é perdoado de novo depois de ele voltar '
      'a entender', () async {
    for (var i = 0; i < 2; i++) {
      ear.say(const HeardFailed());
      await Future<void>.delayed(PatientEar.retryAfter * 2);
      expect(state(), isA<VoiceTalkListening>());
      ear.say(const HeardPartial('Quanto'));
      await pumpEventQueue();
    }
    expect(ear.listens, 3);
  });

  test('sair no meio do tropeço não reabre o microfone', () async {
    ear.say(const HeardFailed());
    await pumpEventQueue();
    await talk().end();
    await Future<void>.delayed(PatientEar.retryAfter * 2);

    expect(ear.listens, 1);
  });
}
