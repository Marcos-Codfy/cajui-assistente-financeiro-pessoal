import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/home_navigation.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// A resposta escrita chegando na tela: frase a frase, com o campo livre e o
/// botão de parar no lugar do microfone.
void main() {
  Future<void> open(WidgetTester tester, ScriptedAssistant assistant) async {
    tester.view.physicalSize = const Size(390, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(assistant: assistant),
        child: const CajuiApp(),
      ),
    );
    await settleAfterTap(tester);
  }

  Future<void> send(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(EditableText).last, question);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settleAfterTap(tester);
  }

  String draft(WidgetTester tester) => tester
      .widget<EditableText>(find.byType(EditableText).last)
      .controller
      .text;

  testWidgets('RN-946 · a primeira frase aparece antes do fim, sem botões e '
      'sem ser anunciada pela metade', (tester) async {
    final assistant = ScriptedAssistant(
      const [AssistantAnswered(r'Sobram R$ 10,00. Posso lançar a luz?')],
      pieces: const [r'Sobram R$ 10,00.'],
    )..hold();
    await open(tester, assistant);

    await send(tester, 'quanto sobra?');

    expect(find.text(r'Sobram R$ 10,00.', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Cajui está respondendo'), findsOneWidget);
    expect(find.text('Ver no Meu mês'), findsNothing);

    assistant.release();
    await settleAfterTap(tester);
    expect(find.widgetWithText(CajuiChip, 'Pode'), findsOneWidget);
    expect(find.bySemanticsLabel('Cajui está respondendo'), findsNothing);
  });

  testWidgets('enquanto ela responde dá para escrever; enviar não perde o '
      'texto, e parar libera a próxima pergunta', (tester) async {
    final assistant = ScriptedAssistant(
      const [AssistantAnswered('Atrasada.'), AssistantAnswered('Certo.')],
      pieces: const ['Sobram dez reais.'],
    )..hold();
    await open(tester, assistant);
    await send(tester, 'quanto sobra?');

    await send(tester, 'e a luz?');
    expect(assistant.asked, hasLength(1));
    expect(draft(tester), 'e a luz?');

    await tester.tap(find.bySemanticsLabel('Parar a resposta'));
    await settleAfterTap(tester);
    expect(find.text('Resposta interrompida'), findsOneWidget);
    expect(find.bySemanticsLabel('Parar a resposta'), findsNothing);

    await send(tester, 'e a luz?');
    expect(assistant.asked, ['quanto sobra?', 'e a luz?']);
    expect(draft(tester), isEmpty);
    assistant.release();
  });

  testWidgets('E-NET-01 · desfazer que não deu volta a oferecer o Desfazer e '
      'diz por quê', (tester) async {
    await tester.pumpWidget(
      CajuiTheme(
        data: CajuiThemeData.light(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AssistantReplyView(
            reply: const AssistantStopped(
              actions: [
                AssistantActionDone(
                  kind: 'recorded',
                  id: 'ia-1',
                  label: 'Padaria',
                  amountCents: 5000,
                ),
              ],
            ),
            onUndo: (_) async => false,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Desfazer'));
    await tester.pump();

    expect(find.text('Desfazer'), findsOneWidget);
    expect(find.byType(CajuiNotice), findsOneWidget);
  });
}
