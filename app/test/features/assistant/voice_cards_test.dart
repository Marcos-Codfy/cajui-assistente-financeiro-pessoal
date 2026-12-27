import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/proposal_field.dart';
import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/money/presentation/money/money_page.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

AssistantProposal _card({int? due}) => AssistantProposal(
  id: 'p1',
  title: 'Cartão novo',
  tool: 'cadastrar_cartao',
  action: 'guardar',
  lines: [if (due != null) (label: 'Vencimento', value: 'dia $due')],
  fields: [
    ProposalField(
      name: 'dia_vencimento',
      label: 'Vencimento',
      kind: ProposalFieldKind.day,
      value: due,
    ),
  ],
  missing: {if (due == null) 'dia_vencimento'},
);

/// Os cartões na conversa por voz, com o app inteiro numa tela de celular.
void main() {
  late FakeEar ear;
  late FakeVoice voice;

  setUp(() {
    ear = FakeEar();
    voice = FakeVoice();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> talk(
    WidgetTester tester,
    ScriptedAssistant assistant, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(assistant: assistant),
          voiceListenerProvider.overrideWithValue(ear),
          jujuVoiceProvider.overrideWithValue(voice),
        ],
        child: const CajuiApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Conversar por voz'));
    await settle(tester);
    ear.say(const HeardFinal('faça o que pedi'));
    await settle(tester);
  }

  double orb(WidgetTester tester) =>
      tester.getSize(find.byType(CajuiVoiceOrb)).height;

  testWidgets('RN-1202 · o orbe encolhe, o toque no dia cala a pergunta e ela '
      'fala a ficha refeita', (tester) async {
    final assistant =
        ScriptedAssistant([
            AssistantAnswered('Em que dia vence?', proposals: [_card()]),
          ])
          ..filled = [
            AssistantAnswered(
              'Vence no dia 10. Posso guardar?',
              proposals: [_card(due: 10)],
            ),
          ];
    await talk(tester, assistant);
    expect(orb(tester), lessThan(140));
    expect(voice.spoken.last, 'Em que dia vence?');

    await tester.ensureVisible(find.text('10'));
    await tester.tap(find.text('10'));
    await settle(tester);
    expect(assistant.fills.single.$2, {'dia_vencimento': 10});
    expect(voice.spoken.last, 'Vence no dia 10. Posso guardar?');
    // Na ficha e no cartão desenhado ao lado.
    expect(find.text('dia 10'), findsWidgets);
    expect(find.text('31'), findsNothing);
  });

  testWidgets('sem cartão, o orbe ocupa o palco', (tester) async {
    await talk(
      tester,
      ScriptedAssistant(const [AssistantAnswered('Tudo certo.')]),
    );
    expect(orb(tester), greaterThan(250));
  });

  testWidgets('com a letra em 200%, os cartões rolam e nada estoura', (
    tester,
  ) async {
    await talk(
      tester,
      ScriptedAssistant([
        AssistantAnswered('Em que dia vence?', proposals: [_card()]),
      ]),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('RN-1207 · por voz a tela não abre sozinha; aberta pelo toque, '
      'o microfone para', (tester) async {
    await talk(
      tester,
      ScriptedAssistant(const [
        AssistantAnswered(
          'Toque no botão para ver.',
          pieces: [ScreenPiece(AppScreen.money)],
        ),
      ]),
    );
    expect(find.byType(MoneyPage), findsNothing);

    await tester.tap(find.text('Abrir Meu dinheiro'));
    await settle(tester);
    expect(find.byType(MoneyPage), findsOneWidget);

    final listens = ear.listens;
    voice.finish();
    await settle(tester);
    expect(ear.listens, listens);
  });
}
