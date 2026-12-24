import 'package:cajui/src/app/cajui_app.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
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

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

/// A linha do cartão na carteira, que abre a fatura; o nome também está no
/// plástico desenhado acima dela.
Finder _cardRow() => find.descendant(
  of: find.byType(CajuiListRow),
  matching: find.text('Cartão da casa'),
);

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CajuiFieldFrame),
  ),
  matching: find.byType(EditableText),
);

/// Fecha no dia 25 e vence no dia 5, pelos contadores: os toques partem do
/// que a tela sugere, 1 e 10.
Future<void> _setDays(WidgetTester tester) async {
  for (var day = 1; day < 25; day++) {
    await tester.tap(find.bySemanticsLabel('Aumentar: Fecha no dia'));
    await tester.pump();
  }
  for (var day = 10; day > 5; day--) {
    await tester.tap(find.bySemanticsLabel('Diminuir: Vence no dia'));
    await tester.pump();
  }
  await _settle(tester);
}

/// O espaço que o formatador põe entre `R$` e o número.
const String _nbsp = BrlFormatter.nbsp;

void main() {
  testWidgets('cadastrar o cartão, comprar em 3× e ver a fatura: o cartão '
      'aparece só como "por onde foi pago", e a parcela vem com o total '
      'comprometido', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          journal: MemoryLedgerJournal(samplePlanEvents),
        ),
        child: const CajuiApp(),
      ),
    );
    await _settle(tester);

    // Cadastro: nome e dias. Não existe campo de número de cartão.
    await openFromHome(tester, 'Cartões');
    await _tap(tester, find.text('Cadastrar cartão'));
    expect(find.textContaining('úmero do cartão'), findsNothing);
    await tester.enterText(_field('Nome do cartão'), 'Cartão da casa');
    await _setDays(tester);
    await _tap(tester, find.text('Guardar'));
    expect(find.textContaining('fecha dia 25 · vence dia 5'), findsWidgets);

    // Compra em 3×, paga no cartão.
    await _tap(tester, find.bySemanticsLabel('Voltar'));
    await openFromHome(tester, 'Lançamentos');
    await _tap(tester, find.text('Gastei'));
    await tester.enterText(_field('Valor'), '96000');
    await tester.enterText(_field('O que foi'), 'Fogão');
    await _tap(tester, find.text('Categoria'));
    await _tap(tester, find.text('Casa'));
    await _tap(tester, find.text('Por onde foi pago'));
    await _tap(tester, find.text('Cartão da casa'));
    await _tap(tester, find.text('Em quantas vezes'));
    await _tap(tester, find.text('3x de R\$${_nbsp}320,00'));

    // RN-313: a parcela nunca aparece sem o total comprometido.
    expect(
      find.textContaining('Total comprometido: R\$${_nbsp}960,00'),
      findsOneWidget,
    );
    // RN-312: compra parcelada não mexe no limite da semana.
    expect(find.textContaining('Resta na semana'), findsNothing);

    await _tap(tester, find.text('Lançar'));
    expect(find.text('Casa · Cartão da casa · hoje'), findsOneWidget);

    // A fatura é calculada: primeira parcela, vencendo em outubro.
    await openFromHome(tester, 'Cartões');
    await _tap(tester, _cardRow());
    expect(find.textContaining('vence em 5 de outubro'), findsOneWidget);
    expect(find.text('parcela 1 de 3'), findsOneWidget);
    // As próximas faturas já dizem o que está comprometido.
    expect(find.text('O que já está comprometido'), findsOneWidget);
  });

  testWidgets('alterar o cartão: a tela abre com os dados dele, o limite '
      'novo vale na fatura e continua existindo um cartão só', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          journal: MemoryLedgerJournal(samplePlanEvents),
        ),
        child: const CajuiApp(),
      ),
    );
    await _settle(tester);
    await openFromHome(tester, 'Cartões');
    await _tap(tester, find.text('Cadastrar cartão'));
    await tester.enterText(_field('Nome do cartão'), 'Cartão da casa');
    await _setDays(tester);
    await _tap(tester, find.text('Guardar'));
    await _tap(tester, _cardRow());

    await _tap(tester, find.bySemanticsLabel('Editar cartão'));
    final name = tester.widget<EditableText>(_field('Nome do cartão'));
    expect(name.controller.text, 'Cartão da casa');
    expect(find.text('fecha dia 25 · vence dia 5'), findsWidgets);
    await tester.enterText(_field('Limite do cartão (opcional)'), '100000');
    await _tap(tester, find.text('Guardar'));

    // De volta à fatura, já com o limite que acabou de ser informado.
    expect(find.textContaining('1.000,00'), findsWidgets);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(CajuiApp)),
    );
    final cards = scope.read(ledgerProvider).value!.cards;
    expect(cards.where((card) => card.name == 'Cartão da casa'), hasLength(1));
    expect(cards.single.creditLimit?.cents, 100000);
  });

  testWidgets('a cor se escolhe nas bolinhas, vendo o cartão, e fica '
      'guardada no cartão', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          journal: MemoryLedgerJournal(samplePlanEvents),
        ),
        child: const CajuiApp(),
      ),
    );
    await _settle(tester);
    await openFromHome(tester, 'Cartões');
    await _tap(tester, find.text('Cadastrar cartão'));
    await tester.enterText(_field('Nome do cartão'), 'Cartão da casa');
    await _setDays(tester);

    expect(find.byType(CajuiCreditCard3D), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('Ipê-roxo'));
    await _tap(tester, find.bySemanticsLabel('Ipê-roxo'));
    await _tap(tester, find.text('Guardar'));

    final scope = ProviderScope.containerOf(
      tester.element(find.byType(CajuiApp)),
    );
    expect(scope.read(ledgerProvider).value!.cards.single.skin, 'ipe-roxo');
  });

  testWidgets('cartão sem limite mostra o convite para informar, que abre '
      'a alteração dele', (tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          journal: MemoryLedgerJournal(samplePlanEvents),
        ),
        child: const CajuiApp(),
      ),
    );
    await _settle(tester);
    await openFromHome(tester, 'Cartões');
    await _tap(tester, find.text('Cadastrar cartão'));
    await tester.enterText(_field('Nome do cartão'), 'Cartão da casa');
    await _setDays(tester);
    await _tap(tester, find.text('Guardar'));

    await _tap(tester, find.text('Informe o limite do cartão'));

    expect(find.text('Editar cartão'), findsOneWidget);
  });

  /// Abre a fatura do cartão da casa, que fecha dia 25 e vence dia 5.
  Future<void> openStatement(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          journal: MemoryLedgerJournal([
            ...samplePlanEvents,
            CardDefined(
              id: 'fato',
              card: CreditCard.create(
                id: 'casa',
                name: 'Cartão da casa',
                closingDay: 25,
                dueDay: 5,
              ).valueOrNull!,
            ),
          ]),
        ),
        child: const CajuiApp(),
      ),
    );
    await _settle(tester);
    await openFromHome(tester, 'Cartões');
    await _tap(tester, _cardRow());
  }

  testWidgets('RN-351 · incluir a parcela que já vinha no cartão, corrigir e '
      'apagar, com Desfazer', (tester) async {
    await openStatement(tester);

    await _tap(tester, find.text('Incluir parcela'));
    await tester.enterText(_field('O que você comprou'), 'TV da sala');
    await tester.enterText(_field('Valor de cada parcela'), '10000');
    await _settle(tester);
    for (var number = 1; number < 4; number++) {
      await _tap(
        tester,
        find.bySemanticsLabel('Aumentar: Qual vem na próxima fatura'),
      );
    }
    expect(find.text('3 já foram pagas'), findsOneWidget);
    expect(find.textContaining('Faltam 7 de 10'), findsOneWidget);
    await _tap(tester, find.text('Guardar'));
    expect(find.text('parcela 4 de 10'), findsOneWidget);

    await _tap(tester, find.text('TV da sala'));
    expect(find.text('Corrigir parcela'), findsOneWidget);
    await _tap(tester, find.text('Apagar parcela'));
    expect(find.text('parcela 4 de 10'), findsNothing);

    await _tap(tester, find.text('Desfazer'));
    expect(find.text('parcela 4 de 10'), findsOneWidget);
  });

  testWidgets('RN-350 · apagar o cartão fecha a fatura dele e o tira da '
      'carteira; Desfazer devolve', (tester) async {
    await openStatement(tester);

    await _tap(tester, find.bySemanticsLabel('Editar cartão'));
    await _tap(tester, find.text('Apagar cartão'));
    expect(find.text('Nenhum cartão ainda'), findsOneWidget);

    await _tap(tester, find.text('Desfazer'));
    expect(_cardRow(), findsOneWidget);
  });

  testWidgets('escrever o nome do banco já escolhe a cor dele', (tester) async {
    await openStatement(tester);
    await _tap(tester, find.bySemanticsLabel('Voltar'));
    await _tap(tester, find.text('Cadastrar cartão'));
    await tester.enterText(_field('Nome do cartão'), 'Nubank da Ana');
    await _settle(tester);

    expect(
      tester.widget<CajuiCreditCard3D>(find.byType(CajuiCreditCard3D)).skin,
      CajuiCardSkin.nubank,
    );
  });
}
