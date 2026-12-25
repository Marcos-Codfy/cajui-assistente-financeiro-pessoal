import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/appearance/appearance_controller.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_page.dart';
import 'package:cajui/src/features/coach/presentation/month_report/month_report_page.dart';
import 'package:cajui/src/features/export/application/report_exporter.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/money/presentation/money/money_page.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/household_book.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// Guarda o que o relatório mandou para o PDF.
final class _Pdf implements ReportExporter {
  final sent = <(MonthReport, String?)>[];

  @override
  Future<void> export(MonthReport report, {String? reading}) async =>
      sent.add((report, reading));
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Abre a conversa, à espera de [reply].
Future<MemoryLedgerJournal> _open(
  WidgetTester tester,
  AssistantReply reply, {
  _Pdf? pdf,
  List<LedgerEvent> events = const [],
  LocalDate? today,
}) async {
  tester.view.physicalSize = const Size(390, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final journal = MemoryLedgerJournal([...samplePlanEvents, ...events]);
  final overrides = testOverrides(
    assistant: ScriptedAssistant([reply]),
    journal: journal,
    today: today,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...overrides,
        reportExporterProvider.overrideWithValue(pdf ?? _Pdf()),
      ],
      child: const CajuiApp(),
    ),
  );
  await _settle(tester);
  await tester.tap(find.bySemanticsLabel('Conversar'));
  await _settle(tester);
  return journal;
}

/// Abre a conversa e pergunta; a resposta é [reply].
Future<MemoryLedgerJournal> _ask(
  WidgetTester tester,
  AssistantReply reply, {
  _Pdf? pdf,
  List<LedgerEvent> events = const [],
}) async {
  final journal = await _open(tester, reply, pdf: pdf, events: events);
  await tester.enterText(find.byType(EditableText), 'me diga uma coisa');
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await _settle(tester);
  return journal;
}

Finder _rowOf(String bill) =>
    find.ancestor(of: find.text(bill), matching: find.byType(CajuiBillRow));

void main() {
  testWidgets('RN-1201 · pagar pela lista da conversa grava, baixa o total e '
      'deixa a conta no lugar', (tester) async {
    final journal = await _ask(
      tester,
      const AssistantAnswered('Estas são as contas.', pieces: [BillsPiece()]),
    );
    int total() => tester
        .widget<CajuiRollingAmount>(find.byType(CajuiRollingAmount).first)
        .cents;
    final before = total();

    await tester.tap(
      find.descendant(of: _rowOf('Aluguel'), matching: find.text('Paguei')),
    );
    await _settle(tester);

    expect(before - total(), 110000);
    expect(
      tester.widget<CajuiBillRow>(_rowOf('Aluguel')).status,
      CajuiBillStatus.paid,
    );
    final facts = await journal.readAll();
    expect(facts.whereType<EntryRecorded>(), hasLength(1));
  });

  testWidgets('RN-1206 · o tema muda na hora, e o Desfazer volta ao que era', (
    tester,
  ) async {
    await _ask(
      tester,
      const AssistantAnswered(
        'Pronto.',
        pieces: [SettingPiece(AppSetting.theme, 'escuro')],
      ),
    );
    bool isDark() =>
        ProviderScope.containerOf(tester.element(find.text('Tema')))
            .read(appearanceProvider);
    expect(isDark(), isTrue);

    await tester.tap(find.text('Desfazer'));
    await _settle(tester);
    expect(isDark(), isFalse);
    expect(find.text('Desfazer'), findsNothing);
  });

  testWidgets('RN-1207 · a tela pedida abre sozinha uma vez, e o botão fica '
      'para voltar a ela', (tester) async {
    await _ask(
      tester,
      const AssistantAnswered(
        'Aqui está.',
        pieces: [ScreenPiece(AppScreen.money)],
      ),
    );
    expect(find.byType(MoneyPage), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Voltar').last);
    await _settle(tester);
    expect(find.byType(MoneyPage), findsNothing);
    expect(find.text('Abrir Meu dinheiro'), findsOneWidget);
  });

  testWidgets('RN-1205 · a capa abre o relatório com a leitura dela, e o PDF '
      'leva os mesmos números', (tester) async {
    final pdf = _Pdf();
    await _ask(
      tester,
      const AssistantAnswered(
        'O mercado foi o que mais pesou.',
        pieces: [ReportPiece(BudgetMonth(2026, 9))],
      ),
      pdf: pdf,
      events: [
        recordedEntry(
          id: 'e1',
          cents: 9000,
          on: testYesterday,
          description: 'Feira',
        ),
      ],
    );
    await tester.tap(find.text('Abrir o relatório'));
    await _settle(tester);
    expect(find.byType(MonthReportPage), findsOneWidget);
    expect(find.text('A leitura da Juju'), findsOneWidget);

    await tester.tap(find.text('PDF'));
    await _settle(tester);
    final (report, reading) = pdf.sent.single;
    expect(report.period.spent.cash, const Money.fromCents(9000));
    expect(reading, 'O mercado foi o que mais pesou.');
  });

  testWidgets('RN-1208 · na véspera, a conta que vence abre a conversa; '
      'dispensada, some', (tester) async {
    await _open(
      tester,
      const AssistantAnswered('Certo.'),
      today: LocalDate(2026, 9, 9),
    );
    expect(find.textContaining('Aluguel vence amanhã'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Fechar aviso').first);
    await _settle(tester);
    expect(find.textContaining('Aluguel vence amanhã'), findsNothing);
  });

  testWidgets('RN-1207 · fatura de um cartão que o aparelho não conhece abre '
      'a carteira, sem quebrar', (tester) async {
    await _ask(
      tester,
      const AssistantAnswered(
        'Aqui está.',
        pieces: [ScreenPiece(AppScreen.statement, itemId: 'sumiu')],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(StatementPage), findsNothing);
  });
}
