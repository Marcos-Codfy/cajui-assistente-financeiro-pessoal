import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/assistant/application/assistant_gateway.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

Future<MemoryLedgerJournal> _open(
  WidgetTester tester, {
  AssistantGateway? assistant,
  List<LedgerEvent> events = const [],
}) async {
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final journal = MemoryLedgerJournal(events);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(assistant: assistant, journal: journal),
      child: const CajuiApp(),
    ),
  );
  await _settle(tester);
  await tester.tap(find.bySemanticsLabel('Conversar'));
  await _settle(tester);
  return journal;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

/// Digita a pergunta e manda pela tecla "enviar" do teclado, como quem usa
/// o app: a seta de enviar saiu (07/12/2026).
Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(EditableText), question);
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.send);
}

void main() {
  testWidgets('RN-1170 · o cadastro entendido aparece num cartão, e o toque '
      'responde àquela proposta uma vez só', (tester) async {
    final assistant = ScriptedAssistant(const [
      AssistantAnswered(
        'Posso guardar?',
        proposals: [
          AssistantProposal(
            id: 'p-1',
            title: 'Cartão novo',
            lines: [(label: 'Vencimento', value: 'dia 10')],
            action: 'guardar',
          ),
        ],
      ),
      AssistantAnswered('Guardei.'),
    ]);
    await _open(tester, assistant: assistant);

    await _ask(tester, 'cadastra o cartão Arara');
    await _settle(tester);
    expect(find.text('Cartão novo'), findsOneWidget);
    expect(find.text('dia 10'), findsOneWidget);
    expect(find.widgetWithText(CajuiChip, 'Sim'), findsNothing);

    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    await _settle(tester);
    expect(assistant.asked.last, 'Sim');
    expect(assistant.proposalIds, [null, 'p-1']);

    // Respondida, a ficha sai: não há segundo "Guardar" para tocar.
    expect(find.text('Guardar'), findsNothing);
    expect(find.text('Guardei.'), findsOneWidget);
    expect(assistant.asked, hasLength(2));
  });
}
