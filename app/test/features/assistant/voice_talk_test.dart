import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/infrastructure/native_voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/home_navigation.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/mute_player.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// A conversa por voz em tela cheia (06/12/2026): de quem é a vez, o
/// microfone que reabre sozinho, o toque que interrompe, o silêncio que
/// encerra e o que acontece sem microfone ou com falha.
void main() {
  late _Ear ear;
  late _Voice voice;
  late ScriptedAssistant assistant;
  late ProviderContainer container;

  setUp(() {
    ear = _Ear();
    voice = _Voice();
    assistant = ScriptedAssistant([
      const AssistantAnswered(r'Sobram R$ 10,00.'),
    ]);
    container = ProviderContainer(
      overrides: [
        ...testOverrides(assistant: assistant, journal: MemoryLedgerJournal()),
        voiceListenerProvider.overrideWithValue(ear),
        jujuVoiceProvider.overrideWithValue(voice),
      ],
    )..listen(voiceTalkProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  VoiceTalkViewModel talk() => container.read(voiceTalkProvider.notifier);
  VoiceTalkState state() => container.read(voiceTalkProvider);

  Future<void> started() async {
    await container.read(jujuTalkProvider.notifier).refresh();
    await talk().start();
  }

  test('abre ouvindo, com a tela acesa', () async {
    await started();

    expect(state(), isA<VoiceTalkListening>());
    expect(ear.listens, 1);
    expect(ear.awake, isTrue);
  });

  test('a pergunta ouvida vai para a conversa escrita, a Juju fala, e ao '
      'terminar o microfone abre de novo', () async {
    await started();
    ear.say(const HeardLevel(0.7));
    await pumpEventQueue();
    expect((state() as VoiceTalkListening).level, 0.7);
    ear.say(const HeardPartial('Quanto'));
    await pumpEventQueue();
    expect(state().spoken, 'Quanto');

    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    expect(assistant.asked, ['Quanto sobra?']);
    // BL-139: da tela de voz, a pergunta pede a resposta curta.
    expect(assistant.voices, [isTrue]);
    final talking = container.read(assistantProvider) as AssistantTalking;
    expect(talking.exchanges.single.$1, 'Quanto sobra?');
    expect(state(), isA<VoiceTalkSpeaking>());
    expect(voice.spoken.single, 'Sobram dez reais.');

    voice.finish();
    await pumpEventQueue();
    expect(state(), isA<VoiceTalkListening>());
    expect(state().reply, r'Sobram R$ 10,00.');
    expect(ear.listens, 2);
  });

  test('tocar no orbe enquanto ela fala cala e já passa a ouvir', () async {
    await started();
    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    await talk().interrupt();

    expect(voice.stops, greaterThanOrEqualTo(1));
    expect(state(), isA<VoiceTalkListening>());
  });

  test('duas escutas seguidas sem ninguém falar encerram a conversa', () async {
    await started();
    ear.say(const HeardNothing());
    await pumpEventQueue();
    expect(state(), isA<VoiceTalkListening>());

    ear.say(const HeardNothing());
    await pumpEventQueue();

    expect(state(), isA<VoiceTalkEnded>());
    expect((state() as VoiceTalkEnded).bySilence, isTrue);
    expect(ear.awake, isFalse);
  });

  test('falar zera a contagem do silêncio', () async {
    await started();
    ear.say(const HeardNothing());
    await pumpEventQueue();
    ear.say(const HeardFinal('Oi'));
    await pumpEventQueue();
    voice.finish();
    await pumpEventQueue();

    ear.say(const HeardNothing());
    await pumpEventQueue();
    expect(state(), isA<VoiceTalkListening>());
  });

  test('sem microfone, a tela diz por quê com o texto do catálogo', () async {
    ear.permission = false;
    await started();

    expect(state(), isA<VoiceTalkDenied>());
    expect(ear.listens, 0);
    expect(
      ErrorTexts.of(ErrorCode.voice01).message,
      contains('precisa do microfone'),
    );
  });

  test('o reconhecedor falhou: pausa com o E-VOICE-02, e continuar volta '
      'a ouvir', () async {
    await started();
    ear.say(const HeardFailed());
    await pumpEventQueue();

    final paused = state() as VoiceTalkPaused;
    expect(paused.problem, ErrorTexts.of(ErrorCode.voice02).message);
    expect(paused.answer, paused.problem);

    talk().resume();
    expect(state(), isA<VoiceTalkListening>());
  });

  test('resposta com erro: pausa com a frase do erro, sem falar', () async {
    assistant = ScriptedAssistant([const AssistantFailed(ErrorCode.net01)]);
    container = ProviderContainer(
      overrides: [
        ...testOverrides(assistant: assistant, journal: MemoryLedgerJournal()),
        voiceListenerProvider.overrideWithValue(ear),
        jujuVoiceProvider.overrideWithValue(voice),
      ],
    )..listen(voiceTalkProvider, (_, _) {});
    await started();

    ear.say(const HeardFinal('Quanto sobra?'));
    await pumpEventQueue();

    expect(state(), isA<VoiceTalkPaused>());
    expect((state() as VoiceTalkPaused).problem, isNotEmpty);
    expect(voice.spoken, isEmpty);
  });

  test('pausar para o ouvido e a voz; sair apaga a tela', () async {
    await started();
    await talk().pause();
    expect(state(), isA<VoiceTalkPaused>());
    expect(ear.stops, greaterThanOrEqualTo(1));

    await talk().end();
    expect(state(), isA<VoiceTalkEnded>());
    expect(ear.awake, isFalse);
  });

  test('cada estado vira um jeito do orbe e uma palavra', () {
    expect(const VoiceTalkListening(level: 0.4).mood, CajuiVoiceMood.listening);
    expect(const VoiceTalkListening(level: 0.4).level, 0.4);
    expect(
      const VoiceTalkThinking(question: 'a').mood,
      CajuiVoiceMood.thinking,
    );
    expect(const VoiceTalkSpeaking(question: 'a', reply: '**b**').answer, 'b');
    expect(const VoiceTalkPaused().mood, CajuiVoiceMood.idle);
    expect(const VoiceTalkPaused().label, 'Pausada');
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
    expect(voice.spoken, isEmpty);
    expect(pops(), hasLength(2), reason: 'ouviu a pergunta');

    assistant.release();
    await settleAfterTap(tester);
    expect(voice.spoken, isNotEmpty, reason: 'ela falou a resposta');
    expect(
      pops(),
      hasLength(2),
      reason: 'ouviu a pergunta; começar a falar não toca nada',
    );

    voice.finish();
    await settleAfterTap(tester);
    expect(pops(), hasLength(3), reason: 'o microfone abriu de novo');
  });

  test('o canal nativo vira acontecimento, e o lixo é ignorado', () {
    expect(
      (NativeVoiceListener.decode({'type': 'level', 'value': 0.5})!
              as HeardLevel)
          .level,
      0.5,
    );
    expect(
      NativeVoiceListener.decode({'type': 'final', 'value': 'oi'}),
      isA<HeardFinal>(),
    );
    expect(
      NativeVoiceListener.decode({'type': 'nothing'}),
      isA<HeardNothing>(),
    );
    expect(NativeVoiceListener.decode({'type': 'level', 'value': 'x'}), isNull);
    expect(NativeVoiceListener.decode('lixo'), isNull);
  });
}

final class _Ear implements VoiceListener {
  bool permission = true;
  bool awake = false;
  int listens = 0;
  int stops = 0;
  StreamController<HeardEvent>? _current;

  void say(HeardEvent event) => _current?.add(event);

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> askPermission() async => permission;

  @override
  Stream<HeardEvent> listen() {
    listens++;
    _current = StreamController<HeardEvent>();
    return _current!.stream;
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> keepAwake({required bool on}) async => awake = on;
}

final class _Voice implements JujuVoice {
  final spoken = <String>[];
  int stops = 0;
  final _events = StreamController<bool>.broadcast();

  void finish() => _events.add(false);

  @override
  Future<JujuVoiceStatus> status() async => const JujuVoiceStatus(
    state: JujuVoiceState.ready,
    progress: 100,
    megabytes: 132,
  );

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<void> speak(String text, {double speed = 1}) async {
    spoken.add(text);
    _events.add(true);
  }

  @override
  Future<void> warm() async {}

  @override
  Future<void> stop() async {
    stops++;
    _events.add(false);
  }

  @override
  Stream<bool> get speaking => _events.stream;
}
