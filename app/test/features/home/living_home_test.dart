import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/core/settings/event_store_preferences.dart';
import 'package:cajui/src/core/storage/memory_event_store.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/month_celebration.dart';
import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/home_navigation.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

BudgetLine _rent() => BudgetLine.create(
  id: 'Aluguel',
  name: 'Aluguel',
  amount: const Money.fromCents(100000),
  group: LineGroup.fixedBill,
  categoryId: 'rent',
).valueOrNull!;

/// Uma casa inventada: salário de [salary] e aluguel de R$ 1.000,00.
BudgetDefined _plan(int salary) => BudgetDefined(
  BudgetPlan(
    salaries: [
      IncomeSource(
        id: 'ana',
        name: 'Ana',
        tender: Tender.cash,
        expectedAmount: Money.fromCents(salary),
        expectedDay: 5,
      ),
    ],
    lines: [_rent()],
    definedAt: DateTime.utc(2026, 9),
  ),
);

MoneyFactKept _informed(int cents) => MoneyFactKept(
  BalanceInformed(
    BalanceAnchor(
      amount: Money.fromCents(cents),
      on: LocalDate(2026, 9, 1),
      definedAt: DateTime.utc(2026, 9),
    ),
  ),
);

EntryRecorded _rentEntry() => EntryRecorded(
  Entry.create(
    id: 'aluguel-pago',
    description: 'Aluguel',
    amount: const Money.fromCents(100000),
    occurredOn: LocalDate(2026, 9, 10),
    category: DefaultCatalog.emptyBook.categoryOf('rent'),
    today: testToday,
    paymentLines: [
      DefaultCatalog.paymentMethods.first.line(const Money.fromCents(100000)),
    ],
  ).valueOrNull!,
);

/// O mês com a única conta dele paga.
List<LedgerEvent> _allPaid() => [
  _plan(300000),
  _rentEntry(),
  MoneyFactKept(
    BillLinked(
      const BillPayment(
        billId: 'Aluguel',
        month: BudgetMonth(2026, 9),
        entryId: 'aluguel-pago',
      ),
      definedAt: DateTime.utc(2026, 9, 10),
    ),
  ),
];

Future<void> _openHome(WidgetTester tester, List<LedgerEvent> events) async {
  tester.view.physicalSize = const Size(400, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(journal: MemoryLedgerJournal(events)),
      child: const CajuiApp(),
    ),
  );
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('Painel'));
  await settleAfterTap(tester);
}

/// O brilho do cartão de rótulo [label].
CajuiGlow _glow(WidgetTester tester, String label) => tester.widget<CajuiGlow>(
  find.descendant(
    of: find.ancestor(
      of: find.text(label),
      matching: find.byType(CajuiStatCard),
    ),
    matching: find.byType(CajuiGlow),
  ),
);

void main() {
  group('MonthCelebration · a festa do mês no verde é uma vez por mês', () {
    const october = BudgetMonth(2026, 10);

    test('escondida, não há festa; à vista, há', () {
      final festa = MonthCelebration(EventStorePreferences(MemoryEventStore()));

      expect(festa.party(october, visible: false), isFalse);
      expect(festa.party(october, visible: true), isTrue);
    });

    test('começada, continua até o app fechar, mesmo escondida', () {
      final festa = MonthCelebration(EventStorePreferences(MemoryEventStore()))
        ..mark(october);

      expect(festa.party(october, visible: false), isTrue);
    });

    test('na próxima abertura, o mesmo mês não tem festa de novo; o '
        'seguinte tem', () async {
      final store = MemoryEventStore();
      MonthCelebration(EventStorePreferences(store)).mark(october);
      await Future<void>.delayed(Duration.zero);

      final reopened = MonthCelebration(EventStorePreferences(store));

      expect(reopened.party(october, visible: true), isFalse);
      expect(reopened.party(october.next, visible: true), isTrue);
    });
  });

  testWidgets('a conversa à vista não gasta a festa do mês no Início '
      'escondido; tocar em Início faz a festa', (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(journal: MemoryLedgerJournal(_allPaid())),
        child: const CajuiApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(CajuiGlow, skipOffstage: false), findsNothing);

    await tester.tap(find.bySemanticsLabel('Painel'));
    await settleAfterTap(tester);

    expect(_glow(tester, 'Falta pagar').celebrateOnAppear, isTrue);
  });

  testWidgets('o pote e o pode gastar da semana saíram do Início (pedido do '
      'dono, 11/10)', (tester) async {
    await _openHome(tester, [_plan(300000)]);

    expect(find.textContaining('Pode gastar'), findsNothing);
    expect(find.textContaining('semana'), findsNothing);
  });

  testWidgets('com tudo pago no mês, há festa na primeira vez à vista', (
    tester,
  ) async {
    await _openHome(tester, _allPaid());

    expect(find.text('Tudo pago neste mês.'), findsOneWidget);
    expect(_glow(tester, 'Falta pagar').celebrateOnAppear, isTrue);
  });

  testWidgets(
    'RN-1131 · com o saldo do banco informado, o Painel diz de onde ele '
    'parte, e não só o que entrou e saiu',
    (tester) async {
      await _openHome(tester, [_plan(300000), _informed(250000)]);

      expect(
        find.text('A partir do saldo que você informou em 1 de setembro.'),
        findsOneWidget,
      );
      expect(find.textContaining('Entrou R'), findsNothing);
    },
  );

  testWidgets('com conta em aberto, não há festa; o saldo informado e '
      'positivo brilha', (tester) async {
    await _openHome(tester, [_plan(300000), _informed(50000)]);

    expect(_glow(tester, 'Falta pagar').celebrateOnAppear, isFalse);
    expect(_glow(tester, 'Saldo').active, isTrue);
  });

  testWidgets('RN-1060 · saldo negativo não brilha', (tester) async {
    await _openHome(tester, [_plan(300000), _informed(0), _rentEntry()]);

    expect(_glow(tester, 'Saldo negativo').active, isFalse);
  });
}
