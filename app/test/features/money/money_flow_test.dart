import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/home_navigation.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

Future<MemoryLedgerJournal> _openMoney(
  WidgetTester tester, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final journal = MemoryLedgerJournal(samplePlanEvents);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(journal: journal),
      child: const CajuiApp(),
    ),
  );
  await settleAfterTap(tester);
  await tester.tap(find.bySemanticsLabel('Painel'));
  await settleAfterTap(tester);
  await tester.tap(find.text('A pagar'));
  await settleAfterTap(tester);
  await tester.tap(find.bySemanticsLabel(RegExp('^Falta pagar')));
  await settleAfterTap(tester);
  return journal;
}

Finder _rowOf(String bill) =>
    find.ancestor(of: find.text(bill), matching: find.byType(CajuiBillRow));

void main() {
  testWidgets('RN-1133 · tocar em "Paguei" já registra, com Desfazer na '
      'mão', (tester) async {
    final journal = await _openMoney(tester);
    expect(find.text('Já paguei'), findsNothing);

    await tester.tap(
      find.descendant(of: _rowOf('Aluguel'), matching: find.text('Paguei')),
    );
    await settleAfterTap(tester);
    expect(find.text('Já paguei'), findsOneWidget);
    expect(
      tester.widget<CajuiBillRow>(_rowOf('Aluguel')).status,
      CajuiBillStatus.paid,
    );
    final facts = await journal.readAll();
    expect(facts.whereType<EntryRecorded>(), hasLength(1));

    await tester.tap(
      find.descendant(
        of: find.byType(CajuiToast),
        matching: find.text('Desfazer'),
      ),
    );
    await settleAfterTap(tester);
    expect(find.text('Já paguei'), findsNothing);
  });

  testWidgets('RN-1133 · tocar na conta abre o pagamento, para outro valor, '
      'dia ou forma', (tester) async {
    final journal = await _openMoney(tester);

    await tester.tap(find.text('Aluguel'));
    await settleAfterTap(tester);
    expect(find.text('Paguei Aluguel'), findsOneWidget);
    await tester.tap(find.widgetWithText(CajuiButton, 'Paguei').last);
    await settleAfterTap(tester);

    expect(find.text('Já paguei'), findsOneWidget);
    final facts = await journal.readAll();
    expect(facts.whereType<EntryRecorded>(), hasLength(1));
  });

  testWidgets('RN-1131 · informar o saldo do banco troca o número da '
      'tela', (tester) async {
    await _openMoney(tester);

    await tester.tap(find.text('Informar o saldo do banco'));
    await settleAfterTap(tester);
    await tester.enterText(find.byType(EditableText).last, '150000');
    await settleAfterTap(tester);
    await tester.tap(find.text('Guardar').last);
    await settleAfterTap(tester);

    expect(find.text('R\$${BrlFormatter.nbsp}1.500,00'), findsWidgets);
    expect(find.text('Acertar o saldo'), findsOneWidget);
  });

  testWidgets('RNF-A11Y · com a letra em 130%, a lista de contas não '
      'estoura', (tester) async {
    await _openMoney(tester, textScale: 1.3);

    expect(tester.takeException(), isNull);
    expect(_rowOf('Aluguel'), findsOneWidget);
  });
}
