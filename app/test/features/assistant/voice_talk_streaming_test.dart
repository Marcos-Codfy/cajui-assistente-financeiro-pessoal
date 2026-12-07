import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_words.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// BL-138 · na conversa por voz, a resposta chega aos pedaços: ela começa a
/// falar na primeira frase, e a resposta inteira só completa e fecha a fala.
void main() {
  late FakeEar ear;
  late FakeVoice voice;
  late ScriptedAssistant assistant;

  setUp(() {
    ear = FakeEar();
    voice = FakeVoice();
  });

  ProviderContainer streaming(
    List<String> pieces,
    String text, {
    int? resetAfter,
  }) {
    final scripted = ScriptedAssistant(
      [AssistantAnswered(text)],
      pieces: pieces,
      resetAfter: resetAfter,
    );
    final container = ProviderContainer(
      overrides: [
        ...testOverrides(assistant: scripted, journal: MemoryLedgerJournal()),
        voiceListenerProvider.overrideWithValue(ear),
        jujuVoiceProvider.overrideWithValue(voice),
      ],
    )..listen(voiceTalkProvider, (_, _) {});
    addTearDown(container.dispose);
    assistant = scripted;
    return container;
  }

  Future<VoiceTalkViewModel> open(ProviderContainer container) async {
    await container.read(jujuTalkProvider.notifier).refresh();
    final talk = container.read(voiceTalkProvider.notifier);
    await talk.start();
    return talk;
  }

  test('ela começa a falar na primeira frase, antes da resposta inteira; '
      'só as duas primeiras são faladas, e o aviso da tela fecha', () async {
    final container = streaming([
      'Sobram dez reais.',
      'A luz vence amanhã.',
      'A internet também.',
    ], 'Sobram dez reais. A luz vence amanhã. A internet também.');
    await open(container);
    assistant.hold();

    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    expect(voice.spoken, ['Sobram dez reais.']);
    expect(voice.opened, isTrue);
    expect(voice.appended, ['A luz vence amanhã.']);
    expect(voice.closes, 0, reason: 'a resposta inteira ainda não veio');
    final speaking = container.read(voiceTalkProvider);
    expect(speaking, isA<VoiceTalkSpeaking>());
    expect(speaking.reply, startsWith('Sobram dez reais. A luz'));

    assistant.release();
    await pumpEventQueue();

    expect(voice.appended, ['A luz vence amanhã.', SpokenText.onScreen]);
    expect(voice.closes, 1);
    expect(
      container.read(voiceTalkProvider).reply,
      'Sobram dez reais. A luz vence amanhã. A internet também.',
    );
  });

  test('resposta refeita no caminho: o que já se ouviu fica, nada se '
      'emenda, e a fala fecha', () async {
    final container = streaming(['Sobram dez reais.'], 'Tudo certo.');
    await open(container);

    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    expect(voice.spoken, ['Sobram dez reais.']);
    expect(voice.appended, isEmpty);
    expect(voice.closes, 1);
  });

  test('quando ela termina de falar, o microfone abre de novo', () async {
    final container = streaming(['Tudo certo.'], 'Tudo certo.');
    await open(container);
    ear.say(const HeardFinal('Como está o mês?'));
    await pumpEventQueue();
    final before = ear.listens;

    voice.finish();
    await pumpEventQueue();

    expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
    expect(ear.listens, before + 1);
  });

  test('revisão de 07/12 · frase da rodada em que ela consultou os '
      'lançamentos não come a resposta: a de verdade ganha as suas duas '
      'frases, na mesma fala', () async {
    final container = streaming(
      ['Vou conferir.', 'Tudo certo com o mês.', 'Nada vence hoje.'],
      'Tudo certo com o mês. Nada vence hoje. A luz vence amanhã.',
      resetAfter: 1,
    );
    await open(container);

    ear.say(const HeardFinal('Como está o mês?'));
    await pumpEventQueue();

    expect(voice.spoken, ['Vou conferir.'], reason: 'uma fala só');
    expect(voice.appended, [
      'Tudo certo com o mês.',
      'Nada vence hoje.',
      SpokenText.onScreen,
    ]);
    expect(voice.closes, 1);
  });

  test('BL-143 · o orbe pulsa com o volume da voz dela, e a legenda mostra '
      'a frase que está tocando', () async {
    final container = streaming([
      'Sobram dez reais.',
      'A luz vence amanhã.',
    ], 'Sobram dez reais. A luz vence amanhã.');
    await open(container);
    assistant.hold();
    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    voice.levels.add(0.7);
    voice.sentences.add(1);
    await pumpEventQueue();

    final speaking = container.read(voiceTalkProvider);
    expect(speaking.level, 0.7);
    expect(speaking.answer, 'A luz vence amanhã.');

    // Volume e frase fora da fala não mexem em nada.
    assistant.release();
    voice.finish();
    await pumpEventQueue();
    voice.levels.add(0.9);
    await pumpEventQueue();
    expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
    expect(container.read(voiceTalkProvider).level, 0);
  });
  group('BL-141 · interromper falando', () {
    test('desligado em Ajustes, a escuta por cima da fala nem liga', () async {
      final container = streaming(['Tudo certo.'], 'Tudo certo.');
      await open(container);
      ear.say(const HeardFinal('Como está o mês?'));
      await pumpEventQueue();

      expect(container.read(voiceTalkProvider), isA<VoiceTalkSpeaking>());
      expect(ear.guarding, isFalse);
    });

    test('ligado, a escuta liga no primeiro som dela; quem fala por cima cala a Juju, '
        'e o microfone abre', () async {
      final container = streaming(['Tudo certo.'], 'Tudo certo.');
      container.read(jujuVoicePrefsProvider.notifier).setBargeIn(enabled: true);
      await open(container);
      ear.say(const HeardFinal('Como está o mês?'));
      await pumpEventQueue();
      expect(ear.guarding, isFalse, reason: 'ainda sem som saindo');

      voice.levels.add(0.4);
      await pumpEventQueue();
      expect(ear.guarding, isTrue, reason: 'liga no primeiro som dela');
      final listens = ear.listens;

      ear.barge();
      await pumpEventQueue();

      expect(voice.stops, greaterThan(0));
      expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
      expect(ear.listens, listens + 1);
      expect(ear.guarding, isFalse, reason: 'o microfone é um só');
    });

    test('falar por cima fora da fala não faz nada', () async {
      final container = streaming(['Tudo certo.'], 'Tudo certo.');
      await open(container);
      final listens = ear.listens;

      ear.barge();
      await pumpEventQueue();

      expect(ear.listens, listens);
      expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
    });
  });
}
