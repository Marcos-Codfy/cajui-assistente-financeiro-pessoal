import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/mute_player.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// O modo da Juju no app: a escolha, para onde ela vai e o que a pessoa vê.
void main() {
  const chat = JujuChannel.chat;
  const voice = JujuChannel.voice;
  late MemoryEventStore store;

  setUp(() => store = MemoryEventStore());

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// Abre o app com [assistant]; devolve o que ele guarda.
  Future<ProviderContainer> open(
    WidgetTester tester,
    ScriptedAssistant assistant,
  ) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(
            assistant: assistant,
            preferences: EventStorePreferences(store),
          ),
          voiceListenerProvider.overrideWithValue(FakeEar()),
          jujuVoiceProvider.overrideWithValue(FakeVoice()),
        ],
        child: const CajuiApp(),
      ),
    );
    await settle(tester);
    return ProviderScope.containerOf(tester.element(find.byType(CajuiApp)));
  }

  Future<void> ask(WidgetTester tester) async {
    await tester.enterText(find.byType(EditableText), 'me diga uma coisa');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
  }

  group('RN-1209 · a escolha', () {
    ProviderContainer container() {
      final made = ProviderContainer(
        overrides: testOverrides(
          player: MutePlayer(),
          preferences: EventStorePreferences(store),
        ),
      );
      addTearDown(made.dispose);
      return made;
    }

    test('de fábrica, Pro no chat e Flash na voz', () {
      final fresh = container();
      expect(fresh.read(jujuModeProvider(chat)), JujuMode.pro);
      expect(fresh.read(jujuModeProvider(voice)), JujuMode.flash);
    });

    test('trocar uma não mexe na outra, e vale na abertura seguinte', () async {
      final first = container();
      first.read(jujuModeProvider(voice).notifier).choose(JujuMode.smart);
      await first.read(preferencesStoreProvider).update((saved) => saved);

      final next = container();
      expect(next.read(jujuModeProvider(voice)), JujuMode.smart);
      expect(next.read(jujuModeProvider(chat)), JujuMode.pro);
    });

    test('um modelo que deixou de existir volta ao de fábrica', () async {
      final first = container();
      await first
          .read(preferencesStoreProvider)
          .update((saved) => saved.copyWith(jujuChatMode: 'turbo'));
      expect(container().read(jujuModeProvider(chat)), JujuMode.pro);
    });

    test('as preferências de antes, sem os modelos, continuam lidas', () {
      expect(Preferences.fromJson(const {}).jujuChatMode, isNull);
      const saved = Preferences(jujuChatMode: 'pro', jujuVoiceMode: 'flash');
      expect(Preferences.fromJson(saved.toJson()), saved);
      expect(saved, isNot(const Preferences(jujuChatMode: 'pro')));
    });

    test('cada modo tem nome e explicação próprios', () {
      const modes = JujuMode.values;
      expect({for (final mode in modes) mode.label}, hasLength(modes.length));
      expect({for (final mode in modes) mode.about}, hasLength(modes.length));
    });
  });

  testWidgets('RN-1209 · o modelo só aparece ao tocar para escrever, e a troca '
      'vai com a pergunta seguinte', (tester) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    expect(find.byType(CajuiPickerChip), findsNothing);

    await tester.tap(find.byType(EditableText));
    await settle(tester);
    await tester.tap(find.text('Juju Pro'));
    await settle(tester);
    expect(find.bySemanticsLabel('Juju Pro · padrão, em uso'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Inteligente'));
    await settle(tester);
    expect(find.byType(CajuiSheet), findsNothing);
    expect(container.read(jujuModeProvider(voice)), JujuMode.flash);

    await ask(tester);
    expect(assistant.modes, [JujuMode.smart]);
  });

  testWidgets('o botão de enviar toma o lugar da conversa por voz quando há '
      'texto, manda e devolve o lugar', (tester) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    expect(find.bySemanticsLabel('Conversar por voz'), findsOneWidget);
    expect(find.bySemanticsLabel('Enviar'), findsNothing);

    await tester.enterText(find.byType(EditableText), '   ');
    await tester.pump();
    expect(find.bySemanticsLabel('Enviar'), findsNothing);

    await tester.enterText(find.byType(EditableText), 'me diga uma coisa');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Enviar'));
    await settle(tester);
    expect(assistant.modes, hasLength(1));
    expect(find.text('Certo.'), findsOneWidget);
    expect(find.bySemanticsLabel('Conversar por voz'), findsOneWidget);
  });

  testWidgets('RN-1206 · a Juju troca o modo, diz o que muda e desfaz', (
    tester,
  ) async {
    final assistant = ScriptedAssistant([
      const AssistantAnswered(
        'Pronto.',
        pieces: [SettingPiece(AppSetting.chatMode, 'inteligente')],
      ),
    ]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    await ask(tester);

    expect(container.read(jujuModeProvider(chat)), JujuMode.smart);
    expect(find.text('Modelo do chat'), findsOneWidget);
    expect(find.text(JujuMode.smart.about), findsOneWidget);

    // Trocado em outro lugar, o cartão acompanha.
    container.read(jujuModeProvider(chat).notifier).choose(JujuMode.flash);
    await settle(tester);
    expect(find.text(JujuMode.flash.about), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(container.read(jujuModeProvider(chat)), JujuMode.pro);
  });

  testWidgets('RN-1211 · a resposta diz quem respondeu, só quando o servidor '
      'escolheu', (tester) async {
    final assistant = ScriptedAssistant([
      const AssistantAnswered('Quite antes.', engine: JujuEngine.pro),
      const AssistantAnswered('Certo.'),
    ]);
    await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    await ask(tester);
    expect(find.text('Respondido no Juju Pro'), findsOneWidget);

    await ask(tester);
    // A de antes continua na conversa; a nova não ganhou linha.
    expect(find.text('Certo.'), findsOneWidget);
    expect(find.textContaining('Respondido no'), findsOneWidget);
  });

  testWidgets('RN-1209 · na voz, trocar o modelo pausa e volta a ouvir', (
    tester,
  ) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settle(tester);
    expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
    final leave = find.bySemanticsLabel('Sair da conversa por voz');
    expect(
      tester.getRect(leave).right,
      greaterThan(tester.view.physicalSize.width - 2 * CajuiSpacing.lg),
      reason: 'o X encosta na margem direita',
    );

    await tester.tap(find.text('Juju Flash'));
    await settle(tester);
    expect(container.read(voiceTalkProvider), isA<VoiceTalkPaused>());

    await tester.tap(find.bySemanticsLabel('Juju Pro'));
    await settle(tester);
    expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
    expect(container.read(jujuModeProvider(voice)), JujuMode.pro);
    expect(find.text('Juju Pro'), findsOneWidget);
  });

  testWidgets('RN-1209 · quem já tinha pausado continua em pausa', (
    tester,
  ) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settle(tester);
    await tester.tap(find.text('Pausar'));
    await settle(tester);

    await tester.tap(find.text('Juju Flash'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Juju Pro'));
    await settle(tester);
    expect(container.read(voiceTalkProvider), isA<VoiceTalkPaused>());
  });
}
