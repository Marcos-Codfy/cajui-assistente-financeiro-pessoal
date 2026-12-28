import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/settings/preferences.dart';
import 'package:cajui/src/core/settings/preferences_store.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_page.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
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

    test('quem nunca escolheu fica no Padrão', () {
      expect(container().read(jujuModeProvider), JujuMode.standard);
    });

    test('a escolha vale de novo na abertura seguinte', () async {
      final first = container();
      first.read(jujuModeProvider.notifier).choose(JujuMode.smart);
      expect(first.read(jujuModeProvider), JujuMode.smart);
      await first.read(preferencesStoreProvider).update((saved) => saved);

      expect(container().read(jujuModeProvider), JujuMode.smart);
    });

    test('um modo que deixou de existir volta ao Padrão', () async {
      final first = container();
      await first
          .read(preferencesStoreProvider)
          .update((saved) => saved.copyWith(jujuMode: 'turbo'));
      expect(container().read(jujuModeProvider), JujuMode.standard);
    });

    test('as preferências de antes, sem o modo, continuam lidas', () {
      expect(Preferences.fromJson(const {}).jujuMode, isNull);
      const saved = Preferences(jujuMode: 'pro');
      expect(Preferences.fromJson(saved.toJson()), saved);
      expect(saved, isNot(const Preferences()));
    });

    test('cada modo tem nome e explicação próprios', () {
      const modes = JujuMode.values;
      expect({for (final mode in modes) mode.label}, hasLength(modes.length));
      expect({for (final mode in modes) mode.about}, hasLength(modes.length));
    });
  });

  testWidgets('RN-1209 · em Ajustes, tocar no Pro troca, marca e vai com a '
      'pergunta seguinte', (tester) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    await ask(tester);
    expect(assistant.modes, [JujuMode.standard]);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    // A tela é aberta direto: o caminho por Ajustes tem teste próprio.
    navigator
        .push<void>(
          PageRouteBuilder(pageBuilder: (_, _, _) => const JujuModePage()),
        )
        .ignore();
    await settle(tester);
    expect(find.bySemanticsLabel('Padrão, em uso'), findsOneWidget);
    await tester.tap(find.text('Juju Pro'));
    await settle(tester);
    expect(find.bySemanticsLabel('Juju Pro, em uso'), findsOneWidget);
    expect(find.bySemanticsLabel('Padrão, em uso'), findsNothing);
    navigator.pop();
    await settle(tester);

    await ask(tester);
    expect(assistant.modes, [JujuMode.standard, JujuMode.pro]);
  });

  testWidgets('RN-1206 · a Juju troca o modo, diz o que muda e desfaz', (
    tester,
  ) async {
    final assistant = ScriptedAssistant([
      const AssistantAnswered(
        'Pronto.',
        pieces: [SettingPiece(AppSetting.mode, 'inteligente')],
      ),
    ]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar'));
    await settle(tester);
    await ask(tester);

    expect(container.read(jujuModeProvider), JujuMode.smart);
    expect(find.text('Modo da Juju'), findsOneWidget);
    expect(find.text(JujuMode.smart.about), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await settle(tester);
    expect(container.read(jujuModeProvider), JujuMode.standard);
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

  testWidgets('RN-1209 · a conversa por voz mostra o modo, menos no Padrão', (
    tester,
  ) async {
    final assistant = ScriptedAssistant([const AssistantAnswered('Certo.')]);
    final container = await open(tester, assistant);
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settle(tester);
    expect(find.text('Conversa com a Juju'), findsOneWidget);

    container.read(jujuModeProvider.notifier).choose(JujuMode.flash);
    await settle(tester);
    expect(find.text('Conversa com a Juju · Juju Flash'), findsOneWidget);
    expect(find.byType(CajuiVoiceOrb), findsOneWidget);
  });
}
