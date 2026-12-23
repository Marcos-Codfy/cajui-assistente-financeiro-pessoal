import 'package:cajui/src/app/cajui_app.dart';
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

/// O espaço que o formatador põe entre `R$` e o número.
const String _nbsp = BrlFormatter.nbsp;

String _brl(String digits) => 'R\$$_nbsp$digits';

BudgetLine _line(String id, int cents, LineGroup group, String category) =>
    BudgetLine.create(
      id: id,
      name: id,
      amount: Money.fromCents(cents),
      group: group,
      categoryId: category,
    ).valueOrNull!;

/// Uma casa inventada, com conta de cabeça: salário de [salary], aluguel de
/// R$ 1.000,00 e mercado de R$ 800,00, sem vale e sem dízimo.
BudgetDefined _plan({int salary = 300000}) => BudgetDefined(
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
    lines: [
      _line('Aluguel', 100000, LineGroup.fixedBill, 'rent'),
      _line('Mercado', 80000, LineGroup.dayToDay, 'groceries'),
    ],
    definedAt: DateTime.utc(2026, 9),
  ),
);

EntryRecorded _bakery(int cents, LocalDate on, {String id = 'padaria'}) =>
    EntryRecorded(
      Entry.create(
        id: id,
        description: 'Padaria',
        amount: Money.fromCents(cents),
        occurredOn: on,
        category: DefaultCatalog.emptyBook.categoryOf('groceries'),
        today: testToday,
        paymentLines: [
          PaymentLine(
            paymentMethodId: 'pix',
            kind: PaymentMethodKind.pix,
            amount: Money.fromCents(cents),
          ),
        ],
      ).valueOrNull!,
    );

IncomeReceived _salary(int cents) => IncomeReceived(
  IncomeReceipt(
    id: 'salario',
    sourceId: 'ana',
    tender: Tender.cash,
    amount: Money.fromCents(cents),
    receivedOn: LocalDate(2026, 9, 5),
  ),
);

Future<MemoryLedgerJournal> _openHome(
  WidgetTester tester,
  List<LedgerEvent> events,
) async {
  tester.view.physicalSize = const Size(400, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final journal = MemoryLedgerJournal(events);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(journal: journal),
      child: const CajuiApp(),
    ),
  );
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('Painel'));
  await settleAfterTap(tester);
  return journal;
}

void main() {
  testWidgets('RN-1132 · conta cadastrada e não paga não mexe no saldo: ela '
      'aparece em "falta pagar"', (tester) async {
    await _openHome(tester, [_plan(), _salary(300000)]);

    expect(find.text('Meu saldo'), findsOneWidget);
    expect(find.text(_brl('3.000,00')), findsOneWidget);
    expect(find.text('Falta pagar'), findsOneWidget);
    expect(find.text(_brl('1.000,00')), findsOneWidget);
    expect(find.text('1 conta em aberto'), findsOneWidget);
    // Mercado é gasto do dia a dia, e não conta: só o aluguel é descontado.
    expect(find.text('Depois de pagar tudo'), findsOneWidget);
    expect(find.text(_brl('2.000,00')), findsOneWidget);
  });

  testWidgets('RN-1130 · todo gasto tira do saldo na hora, mesmo dentro do '
      'previsto', (tester) async {
    await _openHome(tester, [
      _plan(),
      _salary(300000),
      _bakery(5000, testToday),
    ]);

    expect(find.text(_brl('2.950,00')), findsOneWidget);
  });

  testWidgets('RN-1060 · saldo que não cobre as contas diz quanto falta, sem '
      'alarme', (tester) async {
    await _openHome(tester, [_plan(), _salary(70000)]);

    expect(find.text('Faltam para pagar tudo'), findsOneWidget);
    expect(find.text(_brl('300,00')), findsOneWidget);
    expect(find.textContaining('déficit'), findsNothing);
    expect(find.textContaining('!'), findsNothing);
  });

  testWidgets('RN-1050 · sem plano, o Início mostra só o saldo, pede o do '
      'banco e não cobra o plano', (tester) async {
    await _openHome(tester, [_bakery(4500, testToday)]);

    expect(find.text('Meu saldo'), findsOneWidget);
    expect(find.textContaining('Informe o saldo do banco'), findsOneWidget);
    expect(find.text('Falta pagar'), findsNothing);
    expect(find.text('Usar como minhas contas'), findsNothing);
  });

  testWidgets('RN-1050 · depois de um mês sem plano, o Início sugere as '
      'contas, e aceitar grava o plano', (tester) async {
    final journal = await _openHome(tester, [
      _bakery(30000, LocalDate(2026, 8, 10), id: 'agosto'),
      _bakery(41000, LocalDate(2026, 9, 2), id: 'setembro'),
    ]);

    expect(find.text('Usar como minhas contas'), findsOneWidget);

    await tester.tap(find.text('Usar como minhas contas'));
    await settleAfterTap(tester);

    final defined = (await journal.readAll()).whereType<BudgetDefined>();
    expect(defined, hasLength(1));
    expect(defined.single.plan.lines, isNotEmpty);
    expect(find.text('Usar como minhas contas'), findsNothing);
  });
}
