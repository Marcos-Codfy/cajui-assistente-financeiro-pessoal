import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/home_navigation.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';
import '../review/review_entries.dart';

Future<void> _open(
  WidgetTester tester, {
  List<LedgerEvent> more = const [],
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(
        journal: MemoryLedgerJournal([...samplePlanEvents, ...more]),
      ),
      child: const CajuiApp(),
    ),
  );
  await settleAfterTap(tester);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await settleAfterTap(tester);
}

MoneyFactKept _note(String id, CoachNoteKind kind, String text) =>
    MoneyFactKept(
      CoachNoted(
        CoachNote(
          id: id,
          kind: kind,
          text: text,
          reviewOn: kind == CoachNoteKind.agreement ? testToday : null,
          definedAt: DateTime.utc(2020),
        ),
      ),
    );

void main() {
  test('RN-1151 · a frase da próxima atitude termina com um ponto só', () {
    for (final month in [5, 10]) {
      final reason = CoachWords.stepReason(
        NextStep(
          NextStepKind.payLate,
          name: 'Luz',
          amount: const Money.fromCents(1000),
          on: LocalDate(2026, month, 9),
        ),
      );
      expect(reason, endsWith('.'));
      expect(reason, isNot(endsWith('..')));
    }
  });

  testWidgets('RN-1140 · criar uma meta, guardar nela e não conseguir tirar '
      'mais do que há', (tester) async {
    await _open(tester);
    await openFromHome(tester, 'Metas');
    await _tap(tester, 'Criar a primeira');

    await tester.enterText(find.byType(EditableText).first, 'Viagem');
    await tester.enterText(find.byType(EditableText).last, '90000');
    await settleAfterTap(tester);
    await _tap(tester, 'Guardar');
    expect(find.text('Viagem'), findsOneWidget);

    await _tap(tester, 'Guardar');
    await tester.enterText(find.byType(EditableText).last, '30000');
    await settleAfterTap(tester);
    await _tap(tester, 'Guardar');
    expect(find.textContaining('faltam R'), findsOneWidget);

    await _tap(tester, 'Tirar');
    await tester.enterText(find.byType(EditableText).last, '30001');
    await settleAfterTap(tester);
    await _tap(tester, 'Guardar');
    expect(find.textContaining('nada mudou'), findsOneWidget);
  });

  testWidgets('RN-1150 · tudo o que a Juju anotou aparece, e dá para '
      'apagar', (tester) async {
    await _open(
      tester,
      more: [
        _note('a', CoachNoteKind.agreement, 'Só dois deliverys'),
        _note('m', CoachNoteKind.memory, 'Recebo por quinzena'),
      ],
    );
    await openFromHome(tester, 'O que a Juju sabe');
    expect(find.text('Hora de conferir'), findsOneWidget);

    await _tap(tester, 'Cumpri');
    expect(find.text('Só dois deliverys'), findsNothing);
    await _tap(tester, 'Apagar');
    expect(find.text('Nada anotado ainda'), findsOneWidget);
  });

  testWidgets('RN-1152 · o relatório soma a semana e troca para o mês, com a '
      'letra em 130%', (tester) async {
    await _open(
      tester,
      textScale: 1.3,
      more: [
        EntryRecorded(
          reviewEntry('feira', categoryId: 'groceries', cents: 5000),
        ),
      ],
    );
    await openFromHome(tester, 'Relatório');

    final card = tester.widget<CajuiStatCard>(find.byType(CajuiStatCard).last);
    expect(card.cents, 5000);
    expect(find.text('Os maiores'), findsOneWidget);

    await _tap(tester, 'Este mês');
    expect(find.textContaining('mês passado'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
