import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/infrastructure/native_juju_voice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_voice.dart';

/// BL-144 · De quem é a voz da Juju: a Dora, que vem do pacote público, ou
/// a Cla, treinada da gravação dela e baixada só do servidor da casa.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BL-144 · a voz escolhida', () {
    test('nome desconhecido ou ausente volta à Dora', () {
      expect(JujuPersona.of(null), JujuPersona.dora);
      expect(JujuPersona.of('ana'), JujuPersona.dora);
      expect(JujuPersona.of('cla'), JujuPersona.cla);
    });

    test('só a Cla desce do servidor', () {
      expect(JujuPersona.dora.fromServer, isFalse);
      expect(JujuPersona.cla.fromServer, isTrue);
    });

    test('trocar a voz cala a fala, avisa o aparelho e grava', () async {
      final voice = FakeVoice();
      final store = _MemoryPreferences();
      final container = ProviderContainer(
        overrides: [
          jujuVoiceProvider.overrideWithValue(voice),
          preferencesStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(jujuVoicePrefsProvider.notifier)
          .setPersona(JujuPersona.cla);
      await pumpEventQueue();

      expect(container.read(jujuVoicePrefsProvider).persona, JujuPersona.cla);
      expect(voice.persona, JujuPersona.cla);
      expect(voice.stops, 1);
      expect(store.current.jujuPersona, 'cla');
    });

    test('a escolha volta ao abrir o app de novo', () {
      final store = _MemoryPreferences()
        ..current = const Preferences(jujuPersona: 'cla');
      final container = ProviderContainer(
        overrides: [
          jujuVoiceProvider.overrideWithValue(FakeVoice()),
          preferencesStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(jujuVoicePrefsProvider).persona, JujuPersona.cla);
    });
  });

  group('BL-144 · o canal nativo', () {
    late List<MethodCall> calls;
    const channel = MethodChannel('test/juju-voice');

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return null;
          });
    });

    test('a Cla baixa do servidor, com a chave no cabeçalho', () async {
      final voice = NativeJujuVoice(
        channel: channel,
        downloads: (path) async => (
          url: 'https://casa.test$path',
          headers: {'authorization': 'Bearer chave-ficticia'},
        ),
      )..choose(JujuPersona.cla);
      await voice.install();
      final args = calls.single.arguments as Map<Object?, Object?>;
      expect(calls.single.method, 'install');
      expect(args['voice'], 'cla');
      expect(args['url'], 'https://casa.test/v1/voices/cla');
      expect(args['headers'], {'authorization': 'Bearer chave-ficticia'});
    });

    test('sem chave, a Cla nem tenta baixar', () async {
      final voice = NativeJujuVoice(
        channel: channel,
        downloads: (_) async => null,
      )..choose(JujuPersona.cla);
      await voice.install();
      expect(calls, isEmpty);
    });

    test('a Dora baixa do pacote público, sem endereço do servidor', () async {
      await NativeJujuVoice(channel: channel).install();
      final args = calls.single.arguments as Map<Object?, Object?>;
      expect(args, {'voice': 'dora'});
    });

    test('a fala vai na voz escolhida', () async {
      final voice = NativeJujuVoice(channel: channel)..choose(JujuPersona.cla);
      await voice.speak('Oi');
      await voice.warm();
      for (final call in calls) {
        expect((call.arguments as Map<Object?, Object?>)['voice'], 'cla');
      }
      expect(calls.map((c) => c.method), ['speak', 'warm']);
    });
  });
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
