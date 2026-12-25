import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_ear.dart';
import 'package:cajui/src/features/assistant/application/juju_ear_status_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/infrastructure/native_juju_ear.dart';
import 'package:cajui/src/features/assistant/presentation/juju_ear_rows.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/home_navigation.dart';
import '../../support/test_scope.dart';

/// O reconhecedor de fala do próprio Cajui (24/12/2026), do lado do app:
/// oferecer, acompanhar o download e apagar.
void main() {
  late _FakeDownload download;
  late FakeEar screen;

  setUp(() {
    download = _FakeDownload();
    screen = FakeEar();
  });

  Future<void> pumpRows(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        jujuEarProvider.overrideWithValue(download),
        voiceListenerProvider.overrideWithValue(screen),
      ],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: CajuiTheme(
          data: CajuiThemeData.light(),
          child: const JujuEarRows(),
        ),
      ),
    ),
  );

  testWidgets('baixar, ver andar sozinho até ficar pronto e apagar', (
    tester,
  ) async {
    await pumpRows(tester);
    await tester.pump();
    expect(find.textContaining('488 MB'), findsOneWidget);
    expect(screen.awake, isFalse);

    await tester.tap(find.text('Baixar o reconhecedor de fala'));
    await tester.pump();
    expect(find.textContaining('0% pronto'), findsOneWidget);

    download.progress = 63;
    await tester.pump(JujuEarStatusController.every);
    await tester.pump();
    expect(find.textContaining('63% pronto'), findsOneWidget);
    expect(screen.awake, isTrue, reason: 'tela apagada derruba o download');

    download.state = JujuVoiceState.ready;
    await tester.pump(JujuEarStatusController.every);
    await tester.pump();
    await tester.tap(find.text('Apagar o reconhecedor de fala'));
    await tester.pump();
    expect(find.text('Baixar o reconhecedor de fala'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(screen.awake, isFalse);
  });

  testWidgets('celular que não aguenta não vê a oferta', (tester) async {
    download.state = JujuVoiceState.unsupported;
    await pumpRows(tester);
    await tester.pump();
    expect(find.byType(CajuiListRow), findsNothing);
  });

  testWidgets('download que falhou diz o que conferir e tenta de novo', (
    tester,
  ) async {
    download.state = JujuVoiceState.failed;
    await pumpRows(tester);
    await tester.pump();
    expect(find.textContaining('900 MB livres'), findsOneWidget);
    await tester.tap(find.text('Baixar o reconhecedor de fala'));
    await tester.pump();
    expect(download.installs, 1);
    download.state = JujuVoiceState.absent;
    await tester.pump(JujuEarStatusController.every);
  });

  testWidgets('conversa por voz que não ouve oferece o reconhecedor ali '
      'mesmo; ouvindo, não oferece', (tester) async {
    final ear = FakeEar();
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(),
          voiceListenerProvider.overrideWithValue(ear),
          jujuVoiceProvider.overrideWithValue(FakeVoice()),
          jujuEarProvider.overrideWithValue(download),
        ],
        child: const CajuiApp(),
      ),
    );
    await settleAfterTap(tester);
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settleAfterTap(tester);
    expect(find.textContaining('reconhecedor de fala'), findsNothing);

    ear.say(const HeardNothing());
    await settleAfterTap(tester);
    ear.say(const HeardNothing());
    await settleAfterTap(tester);

    expect(find.text(ErrorTexts.of(ErrorCode.voice03).message), findsOneWidget);
    await tester.tap(find.text('Baixar o reconhecedor de fala (488 MB)'));
    await tester.pump();
    expect(download.installs, 1);
    expect(find.text('Baixando: 0%'), findsOneWidget);
    download.state = JujuVoiceState.ready;
    await tester.pump(JujuEarStatusController.every);
    await settleAfterTap(tester);
    expect(find.textContaining('Baixando'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('o canal nativo vira retrato, e sem ele o recurso não existe', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('prova/ear');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(
            channel,
            (_) async => {
              'state': 'downloading',
              'progress': 40,
              'megabytes': 488,
            },
          );
    const ear = NativeJujuEar(channel: channel);
    final status = await ear.status();
    expect(status.state, JujuVoiceState.downloading);
    expect((status.progress, status.megabytes), (40, 488));

    messenger.setMockMethodCallHandler(channel, null);
    expect((await ear.status()).state, JujuVoiceState.unsupported);
  });
}

final class _FakeDownload implements JujuEar {
  JujuVoiceState state = JujuVoiceState.absent;
  int progress = 0;
  int installs = 0;

  @override
  Future<JujuVoiceStatus> status() async =>
      JujuVoiceStatus(state: state, progress: progress, megabytes: 488);

  @override
  Future<void> install() async {
    installs++;
    state = JujuVoiceState.downloading;
  }

  @override
  Future<void> remove() async => state = JujuVoiceState.absent;
}
