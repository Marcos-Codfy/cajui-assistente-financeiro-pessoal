import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/money/money_sample.dart';
import 'package:gallery/src/pages/screens/month/month_page.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/shortfall/shortfall_compare_page.dart';

import 'support/gallery_harness.dart';

String _brl(int cents) => BrlFormatter.format(cents);

/// Monta [page] sozinha, num aparelho alto, com o tema claro: a réplica
/// não depende do menu, e o teste dela também não.
Future<void> _mount(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(1280, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = CajuiThemeData.light();
  await tester.pumpWidget(
    WidgetsApp(
      color: theme.colors.surface.base,
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, _, _) => builder(context),
      ),
      builder: (context, child) => CajuiTheme(
        data: theme,
        child: DefaultTextStyle(style: theme.typography.body, child: child!),
      ),
      home: page,
    ),
  );
  await settle(tester);
}

/// O estado [label] do Meu mês, sozinho na tela.
Future<void> _month(WidgetTester tester, String label) => _mount(
  tester,
  Builder(
    builder: MonthPage.variants()
        .singleWhere((variant) => variant.label == label)
        .builder,
  ),
);

void main() {
  group('os números de uma página fecham com os das outras', () {
    test('RN-1136 o que entrou e saiu no Meu mês dá o saldo do Painel', () {
      const october = MonthSample.october;

      expect(october.income, HomeNumbers.income);
      expect(october.wentOut, HomeNumbers.wentOut);
      expect(october.result, HomeNumbers.balance);
    });

    test('RN-1134 o que está em aberto em Meu dinheiro é o "Falta pagar" do '
        'Painel', () {
      final open = MoneySample.october.where(
        (bill) => bill.status != CajuiBillStatus.paid,
      );

      expect(open.fold(0, (sum, bill) => sum + bill.cents), HomeNumbers.toPay);
    });

    test('RN-1050 sem plano, só o que já foi gasto', () {
      expect(MonthSample.noPlan.totalSpent, HomeNumbers.firstSpent);
    });
  });

  group('Meu mês: a tela', () {
    testWidgets('abre em "Para onde foi", com uma fatia por grupo e o saldo '
        'por último', (tester) async {
      await _month(tester, 'Com dados');

      final ring = tester.widget<CajuiRingChart>(find.byType(CajuiRingChart));
      expect(ring.slices.last.label, 'Saldo do mês');
      expect(
        ring.slices.fold(0, (sum, slice) => sum + slice.cents),
        HomeNumbers.income,
      );
      expect(anywhere('Total que entrou'), findsNothing);
    });

    testWidgets('tocar na fatia mostra o que ela tem; tocar de novo volta à '
        'dica', (tester) async {
      await _month(tester, 'Com dados');
      const hint = 'Toque em uma fatia para ver o que tem dentro.';
      expect(anywhere(hint), findsOneWidget);
      final fixed = find.textContaining('Contas fixas · ', skipOffstage: false);

      await tapVisible(tester, fixed);
      expect(anywhere('Aluguel'), findsOneWidget);
      expect(anywhere(hint), findsNothing);

      await tapVisible(tester, fixed);
      expect(anywhere(hint), findsOneWidget);
    });

    testWidgets('trocar a base para "Do que saiu" tira o saldo do anel', (
      tester,
    ) async {
      await _month(tester, 'Com dados');
      await tapVisible(tester, anywhere('Do que saiu'));

      final ring = tester.widget<CajuiRingChart>(find.byType(CajuiRingChart));
      expect(ring.total, HomeNumbers.wentOut);
      expect(
        ring.slices.map((slice) => slice.label),
        isNot(contains('Saldo do mês')),
      );
    });

    testWidgets('RN-1138 a conta: marcar uma conta desce o saldo e o total '
        'em aberto', (tester) async {
      await _month(tester, 'A conta');
      CajuiStatCard card() => tester.widget(find.byType(CajuiStatCard));
      expect(card().cents, HomeNumbers.balance);
      expect(anywhere(_brl(HomeNumbers.toPay)), findsOneWidget);

      await tapVisible(tester, anywhere('Paguei').first);

      expect(card().cents, HomeNumbers.balance - 9990);
      expect(anywhere(_brl(HomeNumbers.toPay - 9990)), findsOneWidget);
    });

    testWidgets('o mês em que saiu mais do que entrou mostra o saldo '
        'negativo, sem exclamação', (tester) async {
      await _month(tester, 'Saiu mais do que entrou');

      expect(anywhere('Saldo do mês, negativo'), findsOneWidget);
      expect(treeTexts(tester).where((text) => text.contains('!')), isEmpty);
    });

    testWidgets('sem nada lançado, a tela diz quando o anel aparece', (
      tester,
    ) async {
      await _month(tester, 'Nada saiu ainda');

      expect(find.byType(CajuiRingChart), findsNothing);
      expect(find.byType(CajuiEmptyState), findsOneWidget);
    });
  });

  testWidgets('a cor da falta compara o mês em que saiu mais do que entrou', (
    tester,
  ) async {
    await _mount(tester, const ShortfallComparePage());

    expect(anywhere('Saldo do mês, negativo'), findsNWidgets(2));
  });
}
