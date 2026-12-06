import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A conversa falada com a Juju (BL-135 e a rodada de UX de 06/12/2026):
/// quem pergunta falando ouve a resposta; o alto-falante fala ou cala; a
/// conversa contínua reabre o microfone; a voz pode ser mais rápida.
void main() {
  late _FakeVoice voice;
  late _MemoryPreferences preferences;
  late ProviderContainer container;

  setUp(() {
    voice = _FakeVoice();
    preferences = _MemoryPreferences();
    container = ProviderContainer(
      overrides: [
        jujuVoiceProvider.overrideWithValue(voice),
        preferencesStoreProvider.overrideWithValue(preferences),
      ],
    )..listen(jujuTalkProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  JujuTalkController talk() => container.read(jujuTalkProvider.notifier);
  JujuVoicePrefsController prefs() =>
      container.read(jujuVoicePrefsProvider.notifier);

  test(
    'pergunta falada volta falada, sem ligar nada, na versão curta',
    () async {
      voice.state = JujuVoiceState.ready;

      await talk().answered(
        0,
        const AssistantAnswered(r'Sobram R$ 10,00. Uma. Duas. Três.'),
        byVoice: true,
      );

      expect(
        voice.spoken.single,
        'Sobram dez reais. Uma. ${SpokenText.onScreen}',
      );
      expect(container.read(jujuTalkProvider).speaking, 0);
    },
  );

  test('pergunta digitada só é falada com "Juju fala sempre"', () async {
    voice.state = JujuVoiceState.ready;
    const reply = AssistantAnswered('Oi.');

    await talk().answered(0, reply, byVoice: false);
    expect(voice.spoken, isEmpty);

    prefs().setAlways(enabled: true);
    await talk().answered(0, reply, byVoice: false);
    expect(voice.spoken, ['Oi.']);
  });

  test('sem a voz baixada ou com erro, fica quieta', () async {
    voice.state = JujuVoiceState.absent;
    await talk().answered(0, const AssistantAnswered('Oi.'), byVoice: true);

    voice.state = JujuVoiceState.ready;
    await talk().answered(
      0,
      const AssistantFailed(ErrorCode.net01),
      byVoice: true,
    );

    expect(voice.spoken, isEmpty);
  });

  test(
    'o alto-falante fala a resposta inteira, e um segundo toque cala',
    () async {
      voice.state = JujuVoiceState.ready;
      const text = 'Uma. Duas. Três.';

      await talk().toggle(2, text);
      expect(voice.spoken.single, 'Uma. Duas. Três.');
      expect(container.read(jujuTalkProvider).speaking, 2);

      await talk().toggle(2, text);
      expect(voice.stops, 1);
      expect(container.read(jujuTalkProvider).speaking, isNull);
    },
  );

  test('conversa contínua: ao terminar a resposta de uma pergunta falada, '
      'o microfone reabre uma vez', () async {
    voice.state = JujuVoiceState.ready;
    prefs().setHandsFree(enabled: true);

    await talk().answered(0, const AssistantAnswered('Oi.'), byVoice: true);
    voice.finish();
    await pumpEventQueue();

    expect(container.read(jujuTalkProvider).listenAgain, 1);
    expect(container.read(jujuTalkProvider).speaking, isNull);
  });

  test('calada no meio, a conversa contínua não reabre o microfone', () async {
    voice.state = JujuVoiceState.ready;
    prefs().setHandsFree(enabled: true);

    await talk().answered(0, const AssistantAnswered('Oi.'), byVoice: true);
    await talk().stop();
    voice.finish();
    await pumpEventQueue();

    expect(container.read(jujuTalkProvider).listenAgain, 0);
  });

  test('pré-carrega: quando a voz fica pronta, o modelo já carrega, e de '
      'novo quando o app volta', () async {
    voice.state = JujuVoiceState.ready;

    await talk().refresh();
    expect(voice.warms, 1);

    await talk().refresh();
    expect(voice.warms, 1, reason: 'já estava pronta: não recarrega à toa');

    await talk().warm();
    expect(voice.warms, 2);
  });

  test('voz mais rápida vai com a velocidade de 1,15', () async {
    voice.state = JujuVoiceState.ready;
    prefs().setFaster(enabled: true);

    await talk().toggle(0, 'Oi.');

    expect(voice.speeds.single, JujuVoicePrefsController.fasterSpeed);
  });

  test('desligar "fala sempre" cala na hora, e as escolhas ficam '
      'guardadas', () async {
    prefs()
      ..setAlways(enabled: true)
      ..setHandsFree(enabled: true)
      ..setFaster(enabled: true)
      ..setAlways(enabled: false);
    await pumpEventQueue();

    expect(voice.stops, 1);
    final saved = Preferences.fromJson(preferences.current.toJson());
    expect(saved.jujuSpeaks, isFalse);
    expect(saved.jujuHandsFree, isTrue);
    expect(saved.jujuFaster, isTrue);
  });

  test('baixar: a linha de Ajustes acompanha até a voz ficar pronta, e a '
      'conversa passa a mostrar o alto-falante', () async {
    voice.state = JujuVoiceState.absent;
    container.listen(jujuVoiceStatusProvider, (_, _) {});
    final control = container.read(jujuVoiceStatusProvider.notifier);
    await control.refresh();
    expect(container.read(jujuVoiceStatusProvider).megabytes, 132);

    await control.install();
    expect(voice.installs, 1);
    expect(
      container.read(jujuVoiceStatusProvider).state,
      JujuVoiceState.downloading,
    );

    voice.state = JujuVoiceState.ready;
    await control.refresh();
    await pumpEventQueue();
    expect(container.read(jujuVoiceStatusProvider).state, JujuVoiceState.ready);
    expect(container.read(jujuTalkProvider).ready, isTrue);
  });
}

final class _FakeVoice implements JujuVoice {
  JujuVoiceState state = JujuVoiceState.absent;
  final spoken = <String>[];
  final speeds = <double>[];
  int installs = 0;
  int stops = 0;
  int warms = 0;
  final _events = StreamController<bool>.broadcast();

  /// A fala acabou, como o lado nativo avisa.
  void finish() => _events.add(false);

  @override
  Future<JujuVoiceStatus> status() async =>
      JujuVoiceStatus(state: state, progress: 40, megabytes: 132);

  @override
  Future<void> install() async {
    installs++;
    state = JujuVoiceState.downloading;
  }

  @override
  Future<void> remove() async => state = JujuVoiceState.absent;

  @override
  Future<void> speak(String text, {double speed = 1}) async {
    spoken.add(text);
    speeds.add(speed);
    _events.add(true);
  }

  @override
  Future<void> warm() async => warms++;

  @override
  Future<void> stop() async {
    stops++;
    _events.add(false);
  }

  @override
  Stream<bool> get speaking => _events.stream;
}

final class _MemoryPreferences implements PreferencesStore {
  Preferences current = const Preferences();

  @override
  Preferences read() => current;

  @override
  Future<void> update(Preferences Function(Preferences current) change) async {
    current = change(current);
  }
}
