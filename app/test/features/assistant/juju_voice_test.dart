import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_speaks_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status_controller.dart';
import 'package:cajui/src/features/assistant/application/speak_reply.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Juju falando as respostas (BL-135): só quando a pessoa liga e a voz
/// já está no aparelho, e com o texto escrito para a voz.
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
    );
  });
  tearDown(() => container.dispose());

  Future<void> speak(AssistantReply reply) =>
      container.read(speakReplyProvider).call(reply);

  test('desligada (o padrão), a Juju não fala', () async {
    voice.state = JujuVoiceState.ready;

    await speak(const AssistantAnswered(r'Sobram R$ 10,00.'));

    expect(voice.spoken, isEmpty);
  });

  test('ligada e com a voz no aparelho, fala o valor por extenso', () async {
    voice.state = JujuVoiceState.ready;
    container.read(jujuSpeaksProvider.notifier).set(enabled: true);

    await speak(const AssistantAnswered(r'Sobram R$ 1.240,50.'));

    expect(voice.spoken, [
      'Sobram mil duzentos e quarenta reais e cinquenta centavos.',
    ]);
  });

  test('ligada, mas sem a voz baixada, fica quieta', () async {
    voice.state = JujuVoiceState.absent;
    container.read(jujuSpeaksProvider.notifier).set(enabled: true);

    await speak(const AssistantAnswered('Oi.'));

    expect(voice.spoken, isEmpty);
  });

  test('erro não é falado: a mensagem fica na tela', () async {
    voice.state = JujuVoiceState.ready;
    container.read(jujuSpeaksProvider.notifier).set(enabled: true);

    await speak(const AssistantFailed(ErrorCode.net01));

    expect(voice.spoken, isEmpty);
  });

  test('auditoria · desligar a voz cala a fala que estava tocando', () {
    container.read(jujuSpeaksProvider.notifier).set(enabled: true);
    expect(voice.stops, 0);

    container.read(jujuSpeaksProvider.notifier).set(enabled: false);

    expect(voice.stops, 1);
  });

  test('a escolha fica guardada nas preferências', () async {
    container.read(jujuSpeaksProvider.notifier).set(enabled: true);
    await Future<void>.delayed(Duration.zero);

    expect(preferences.current.jujuSpeaks, isTrue);
    expect(
      Preferences.fromJson(preferences.current.toJson()).jujuSpeaks,
      isTrue,
    );
  });

  test('baixar: a linha de Ajustes acompanha até a voz ficar pronta', () async {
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
    expect(container.read(jujuVoiceStatusProvider).state, JujuVoiceState.ready);
  });
}

final class _FakeVoice implements JujuVoice {
  JujuVoiceState state = JujuVoiceState.absent;
  final spoken = <String>[];
  int installs = 0;
  int stops = 0;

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
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;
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
