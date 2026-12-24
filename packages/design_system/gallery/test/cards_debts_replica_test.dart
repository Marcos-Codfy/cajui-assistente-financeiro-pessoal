import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/pages/screens/debts/debt_sample.dart';
import 'package:gallery/src/pages/screens/home/home_links.dart';
import 'package:gallery/src/pages/screens/statement/card_sample.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

import 'support/gallery_harness.dart';

String _brl(int cents) => BrlFormatter.format(cents);

/// O botão de mais ou de menos do contador [label].
Finder _step(String label, CajuiIconData icon) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is CajuiStepper && widget.label == label,
    skipOffstage: false,
  ),
  matching: find.byWidgetPredicate(
    (widget) => widget is CajuiIcon && widget.icon == icon,
    skipOffstage: false,
  ),
  skipOffstage: false,
);

CajuiProgressRing _ring(WidgetTester tester) => tester.widget(
  find.byWidgetPredicate(
    (widget) => widget is CajuiProgressRing && widget.semanticLabel != null,
    skipOffstage: false,
  ),
);

Future<void> _open(
  WidgetTester tester,
  GalleryDestination page,
  String state,
) async {
  await openGallery(tester, page: page);
  await pickVariant(tester, state);
}

void main() {
  test('o que falta das dívidas é o que o Início mostra', () {
    const card = CardSample.purple;
    expect(
      DebtSample.loan.owed + card.installments.first.cents + card.committed,
      HomeLinks.owed,
    );
  });

  test('RN-533 pagar mais só adianta quando muda o número de parcelas', () {
    expect(DebtSample.loan.paymentsWith(5000), 4);
    expect(DebtSample.loan.paymentsWith(10000), 3);
    expect(DebtSample.phone.paymentsWith(10000), 0);
  });

  group('Cartões', () {
    testWidgets('a fatura mostra a parcela 4 de 10 e o limite livre', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.statement, 'Com dados');

      expect(anywhere('parcela 4 de 10'), findsOneWidget);
      expect(
        anywhere('${_brl(243000)} livres de ${_brl(500000)}'),
        findsOneWidget,
      );
    });

    testWidgets('"Paguei a fatura" devolve o limite, e dá para desfazer', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.statement, 'Com dados');
      await tapVisible(tester, anywhere('Paguei a fatura'));

      expect(
        anywhere('${_brl(367000)} livres de ${_brl(500000)}'),
        findsOneWidget,
      );
      await tapVisible(tester, anywhere('Desfazer pagamento'));
      expect(anywhere('Paguei a fatura'), findsOneWidget);
    });

    testWidgets('o nome do banco escolhe a cor, até a pessoa escolher outra', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.statement, 'Cadastrar cartão');
      CajuiCreditCard3D plastic() =>
          tester.widget(find.byType(CajuiCreditCard3D, skipOffstage: false));

      final name = find.byType(EditableText, skipOffstage: false).first;
      await tester.ensureVisible(name);
      await tester.enterText(name, 'Inter da casa');
      await settle(tester);
      expect(plastic().skin, CajuiCardSkin.inter);

      await tester.enterText(name, 'Cartão da loja');
      await settle(tester);
      expect(plastic().skin, CajuiCardSkin.cajui);
    });

    testWidgets('sem o valor, a prévia da parcela pede o valor', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.statement, 'Incluir parcela');

      expect(
        anywhere('Digite o valor para ver quando termina.'),
        findsOneWidget,
      );
    });
  });

  group('Dívidas', () {
    testWidgets('RN-540 o destaque é quando acaba, e a parcela do cartão fica '
        'à parte', (tester) async {
      await _open(tester, GalleryDestination.debts, 'Com dívidas');

      expect(anywhere('maio de 2027'), findsOneWidget);
      expect(anywhere('Faltam ${_brl(HomeLinks.owed)}'), findsOneWidget);
      expect(anywhere('Dentro dos cartões'), findsOneWidget);
    });

    testWidgets('marcar a parcela do mês avança o anel, e desfazer volta', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.debts, 'Uma dívida por inteiro');
      expect(_ring(tester).done, 6);

      await tapVisible(tester, anywhere('Paguei'));
      expect(_ring(tester).done, 7);
      await tapVisible(tester, anywhere('Desfazer'));
      expect(_ring(tester).done, 6);
    });

    testWidgets('a prévia muda com as parcelas pagas', (tester) async {
      await _open(tester, GalleryDestination.debts, 'Corrigir dívida');
      expect(anywhere('Faltam 4 de 10: ${_brl(84800)}'), findsOneWidget);

      await tapVisible(tester, _step('Quantas já pagou', CajuiIconData.plus));
      expect(anywhere('Faltam 3 de 10: ${_brl(63600)}'), findsOneWidget);
      expect(anywhere('Termina em dezembro de 2026.'), findsOneWidget);
    });

    testWidgets('a quitada não tem parcela a pagar, e a web não cadastra', (
      tester,
    ) async {
      await _open(tester, GalleryDestination.debts, 'Dívida quitada');
      expect(anywhere('Quitada. Fica no histórico.'), findsOneWidget);
      expect(anywhere('Paguei'), findsNothing);

      await pickVariant(tester, 'Consulta pela web');
      expect(
        find.widgetWithText(
          CajuiButton,
          'Cadastrar dívida',
          skipOffstage: false,
        ),
        findsNothing,
      );
    });
  });
}
