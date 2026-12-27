import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/proposal_field.dart';
import 'package:cajui/src/features/assistant/application/proposal_field_kind.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_chips.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

AssistantProposal _card(String id, String name, {int? due}) =>
    AssistantProposal(
      id: id,
      title: 'Cartão novo',
      tool: 'cadastrar_cartao',
      action: 'guardar',
      lines: [
        (label: 'Nome', value: name),
        if (due != null) (label: 'Vencimento', value: 'dia $due'),
      ],
      fields: [
        ProposalField(
          name: 'nome',
          label: 'Nome',
          kind: ProposalFieldKind.text,
          value: name,
        ),
        ProposalField(
          name: 'dia_vencimento',
          label: 'Vencimento',
          kind: ProposalFieldKind.day,
          value: due,
        ),
      ],
      missing: {if (due == null) 'dia_vencimento'},
    );

AssistantActionDone _saved(String id, String label) => AssistantActionDone(
  kind: 'cardSaved',
  id: id,
  label: label,
  amountCents: 0,
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump(const Duration(milliseconds: 700));
}

Future<void> _ask(
  WidgetTester tester,
  ScriptedAssistant assistant, [
  String question = 'cadastra os cartões',
]) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(assistant: assistant),
      child: const CajuiApp(),
    ),
  );
  await _settle(tester);
  await tester.tap(find.bySemanticsLabel('Conversar'));
  await _settle(tester);
  await tester.enterText(find.byType(EditableText), question);
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await _settle(tester);
}

void main() {
  testWidgets('RN-1202 · o dia que falta já abre a grade, e um toque nele '
      'completa sem virar pergunta', (tester) async {
    final assistant =
        ScriptedAssistant([
            AssistantAnswered(
              'Jabuti. Em que dia a fatura vence?',
              proposals: [_card('p1', 'Jabuti')],
              batchId: 'p1',
            ),
            AssistantAnswered(
              'Guardei Jabuti.',
              actions: [_saved('c1', 'Jabuti')],
            ),
          ])
          ..filled = [
            AssistantAnswered(
              'Jabuti, vence no dia 10. Posso guardar?',
              proposals: [_card('p1', 'Jabuti', due: 10)],
              batchId: 'p1',
            ),
          ];
    await _ask(tester, assistant);

    // Com a ficha aberta, nenhuma sugestão de assunto a empurra.
    expect(find.byType(AssistantChips), findsNothing);
    // Faltando o dia, "Guardar" não responde.
    await tester.tap(find.text('Guardar'), warnIfMissed: false);
    await _settle(tester);
    expect(assistant.asked, hasLength(1));

    await tester.tap(find.text('10'));
    await _settle(tester);
    expect(assistant.fills.single.$1, 'p1');
    expect(assistant.fills.single.$2, {'dia_vencimento': 10});
    expect(assistant.asked, hasLength(1));
    expect(find.text('dia 10'), findsOneWidget);
    expect(find.text('31'), findsNothing);

    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect(assistant.proposalIds.last, 'p1');
    expect(find.byType(AssistantChips), findsOneWidget);
    expect(find.text('Guardar'), findsNothing);
    expect(find.text('Desfazer'), findsOneWidget);
    expect(find.text('Sim'), findsNothing);
  });

  testWidgets('RN-1204 · guardar um dos dois deixa o outro esperando, e no '
      'fim os dois têm Desfazer', (tester) async {
    final assistant = ScriptedAssistant([
      AssistantAnswered(
        'Preparei 2: Jabuti e Arara. Posso guardar tudo?',
        proposals: [
          _card('p1', 'Jabuti', due: 10),
          _card('p2', 'Arara', due: 12),
        ],
        batchId: 'lote:p1+p2',
      ),
      AssistantAnswered(
        'Guardei Arara. Posso guardar Jabuti?',
        actions: [_saved('c2', 'Arara')],
        proposals: [_card('p1', 'Jabuti', due: 10)],
        batchId: 'p1',
      ),
      AssistantAnswered('Guardei Jabuti.', actions: [_saved('c1', 'Jabuti')]),
    ]);
    await _ask(tester, assistant);
    expect(find.text('Guardar tudo'), findsOneWidget);

    await tester.tap(find.text('Arara'));
    await _settle(tester);
    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect(assistant.proposalIds.last, 'p2');
    expect(find.text('Guardar tudo'), findsNothing);

    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect(assistant.proposalIds.last, 'p1');
    expect(find.text('Desfazer'), findsNWidgets(2));
    expect(find.text('Desfazer tudo'), findsOneWidget);
  });

  testWidgets('RN-1204 · "Guardar tudo" responde ao conjunto; com um '
      'incompleto, espera', (tester) async {
    final assistant =
        ScriptedAssistant([
            AssistantAnswered(
              'Arara: em que dia a fatura vence?',
              proposals: [_card('p1', 'Jabuti', due: 10), _card('p2', 'Arara')],
              batchId: 'lote:p1+p2',
            ),
            const AssistantAnswered('Pronto.'),
          ])
          ..filled = [
            AssistantAnswered(
              'Posso guardar tudo?',
              proposals: [
                _card('p1', 'Jabuti', due: 10),
                _card('p2', 'Arara', due: 12),
              ],
              batchId: 'lote:p1+p2',
            ),
          ];
    await _ask(tester, assistant);
    expect(find.text('Falta: vencimento'), findsOneWidget);
    await tester.tap(find.text('Guardar tudo'), warnIfMissed: false);
    await _settle(tester);
    expect(assistant.asked, hasLength(1));

    await tester.tap(find.text('12'));
    await _settle(tester);
    await tester.tap(find.text('Guardar tudo'));
    await _settle(tester);
    expect(assistant.proposalIds.last, 'lote:p1+p2');
  });

  testWidgets('RN-1202 · sem rede, a ficha fica como estava e o segundo toque '
      'repete o mesmo pedido', (tester) async {
    final assistant = ScriptedAssistant([
      AssistantAnswered(
        'Posso guardar?',
        proposals: [_card('p1', 'Jabuti', due: 10)],
      ),
      const AssistantFailed(ErrorCode.net01),
      AssistantAnswered('Guardei.', actions: [_saved('c1', 'Jabuti')]),
    ]);
    await _ask(tester, assistant);

    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect(find.text('Cartão novo'), findsOneWidget);
    expect(find.text('Desfazer'), findsNothing);

    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect(assistant.requestIds[1], assistant.requestIds[2]);
    expect(find.text('Desfazer'), findsOneWidget);
  });
}
