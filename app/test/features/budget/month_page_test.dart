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
import '../review/review_entries.dart';

Future<MemoryLedgerJournal> _openMonth(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final journal = MemoryLedgerJournal([
    ...samplePlanEvents,
    EntryRecorded(
      reviewEntry(
        'feira',
        categoryId: 'groceries',
        cents: 8000,
        description: 'Feira do bairro',
      ),
    ),
  ]);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(journal: journal),
      child: const CajuiApp(),
    ),
  );
  await settleAfterTap(tester);
  await openFromHome(tester, 'Meu mês');
  return journal;
}

Finder _rowOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(CajuiBillRow));

void main() {
  testWidgets('RN-1160 · tocar na fatia mostra o que tem dentro dela', (
    tester,
  ) async {
    await _openMonth(tester);

    expect(find.byType(CajuiRingChart), findsOneWidget);
    expect(find.text('Feira do bairro'), findsNothing);
    final group = find.descendant(
      of: find.byType(CajuiRingChart),
      matching: find.textContaining('Supermercado'),
    );
    await tester.ensureVisible(group.last);
    await tester.tap(group.last);
    await settleAfterTap(tester);

    expect(find.text('Feira do bairro'), findsWidgets);
    // Nada entrou: não há saldo do mês para mostrar no anel.
    expect(find.text('Saldo do mês'), findsNothing);
  });

  testWidgets('RN-1138 · o salário só entra na conta com "Caiu", e volta com '
      '"Desfazer"', (tester) async {
    final journal = await _openMonth(tester);
    await tester.tap(find.text('A conta'));
    await settleAfterTap(tester);

    await tester.tap(
      find.descendant(of: _rowOf('Renda'), matching: find.text('Caiu')),
    );
    await settleAfterTap(tester);

    expect((await journal.readAll()).whereType<IncomeReceived>(), hasLength(1));
    expect(
      tester.widget<CajuiBillRow>(_rowOf('Renda')).status,
      CajuiBillStatus.paid,
    );

    await tester.tap(
      find.descendant(of: _rowOf('Renda'), matching: find.text('Desfazer')),
    );
    await settleAfterTap(tester);

    expect(
      tester.widget<CajuiBillRow>(_rowOf('Renda')).status,
      CajuiBillStatus.open,
    );
  });

  testWidgets('RN-1161 · o que falta pagar vem depois do saldo, e "Paguei" '
      'leva para o que saiu', (tester) async {
    await _openMonth(tester);
    await tester.tap(find.text('A conta'));
    await settleAfterTap(tester);

    final balance = tester.getTopLeft(find.textContaining('Saldo do mês')).dy;
    expect(
      tester.getTopLeft(find.text('Falta pagar')).dy,
      greaterThan(balance),
    );

    await tester.tap(
      find.descendant(of: _rowOf('Aluguel'), matching: find.text('Paguei')),
    );
    await settleAfterTap(tester);

    expect(_rowOf('Aluguel'), findsNothing);
    expect(find.text('Aluguel'), findsWidgets);
  });

  testWidgets('os vencimentos do mês vêm na linha do tempo, com a frase de '
      'cada conta', (tester) async {
    await _openMonth(tester);
    await tester.tap(find.text('A conta'));
    await settleAfterTap(tester);

    final timeline = find.byType(CajuiTimeline);
    await tester.ensureVisible(timeline);
    expect(
      find.descendant(of: timeline, matching: find.textContaining('dia ')),
      findsWidgets,
    );
  });
}
