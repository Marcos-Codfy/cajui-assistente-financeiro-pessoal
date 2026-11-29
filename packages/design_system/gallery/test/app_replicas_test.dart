import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart' show DefaultMaterialLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/pages/screens/home/home_links.dart';
import 'package:gallery/src/pages/screens/home/home_numbers.dart';
import 'package:gallery/src/pages/screens/month/month_page.dart';
import 'package:gallery/src/pages/screens/month/month_sample.dart';
import 'package:gallery/src/pages/screens/shortfall/shortfall_compare_page.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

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

/// Os textos de todos os estados da tela aberta, um por um.
Future<List<String>> _allStates(WidgetTester tester) async {
  final texts = <String>[];
  for (final label in variantLabels(tester)) {
    await pickVariant(tester, label);
    texts.addAll(treeTexts(tester));
  }
  return texts;
}

void main() {
  group('Meu mês: as contas fecham com as do Início', () {
    test('RN-111 outubro sobra o mesmo que o Início mostra', () {
      const october = MonthSample.october;

      expect(october.totalOut, HomeNumbers.totalOut);
      expect(october.voucherCovered, HomeNumbers.voucher);
      expect(october.outOfPocket, HomeNumbers.outOfPocket);
      expect(october.result, HomeNumbers.leftover);
      expect(october.spentPercent, 69);
    });

    test('RN-1060 no mês que não fecha, falta o mesmo que o Início diz', () {
      const tight = MonthSample.tight;

      expect(tight.totalOut, HomeNumbers.tightTotalOut);
      expect(tight.closes, isFalse);
      expect(-tight.result, HomeNumbers.tightOutOfPocket - HomeNumbers.income);
      expect(tight.spentPercent, 107);
    });

    test('RN-604 sem renda, o já gasto não tem proporção', () {
      const first = MonthSample.noPlan;

      expect(first.totalOut, HomeNumbers.firstSpent);
      expect(first.voucherCovered, 0);
      expect(first.spentPercent, isNull);
    });

    test('RN-1005 a categoria conta o maior entre previsto e gasto', () {
      expect(
        MonthSample.counted((name: 'Luz', planned: 18000, spent: 16540)),
        18000,
      );
      expect(
        MonthSample.counted((name: 'Mercado', planned: 70000, spent: 74230)),
        74230,
      );
    });
  });

  group('Meu mês: a tela', () {
    testWidgets('com dados mostra a renda nas duas moedas, os grupos e a '
        'sobra', (tester) async {
      await _month(tester, 'Com dados');

      for (final text in const [
        'Meu mês',
        'Sobra de outubro',
        'Renda do mês',
        'Dinheiro',
        'Vale alimentação',
        'Contas fixas',
        'Assinaturas',
        'Gastos do dia a dia',
        'Parcelas de dívida',
        'Dízimo',
        'Total que sai',
        'Vencimentos do mês',
        'Para onde foi',
        'Levar para planilha',
        '69%',
      ]) {
        expect(anywhere(text), findsWidgets, reason: text);
      }
      expect(anywhere(_brl(HomeNumbers.totalOut)), findsWidgets);
    });

    testWidgets('o mês que não fecha diz quanto falta, sem exclamação', (
      tester,
    ) async {
      await _month(tester, 'Mês que não fecha');

      expect(anywhere('Faltam para fechar outubro'), findsOneWidget);
      expect(anywhere('Falta para o mês fechar'), findsOneWidget);
      expect(anywhere('É a meta de corte do mês'), findsOneWidget);
      expect(anywhere('107%'), findsOneWidget);
      expect(anywhere('Sobra de outubro'), findsNothing);
      expect(treeTexts(tester).where((text) => text.contains('!')), isEmpty);
    });

    testWidgets('sem plano, não há número no alto nem proporção', (
      tester,
    ) async {
      await _month(tester, 'Sem plano');

      expect(anywhere('Sobra de outubro'), findsNothing);
      expect(anywhere('Faltam para fechar outubro'), findsNothing);
      expect(anywhere('Entradas do mês'), findsOneWidget);
      expect(anywhere('—'), findsOneWidget);
      expect(anywhere('Vencimentos do mês'), findsNothing);
    });
  });

  group('Fatura', () {
    testWidgets('o título é o cartão, com o limite livre e as duas faturas', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.statement);

      expect(anywhere('Cartão roxo'), findsOneWidget);
      expect(anywhere('FECHA DIA 28 · VENCE DIA 5'), findsOneWidget);
      expect(anywhere('Limite livre'), findsOneWidget);
      expect(
        anywhere('Fatura fechada · vence em 5 de outubro'),
        findsOneWidget,
      );
      expect(
        anywhere('compras à vista ${_brl(109000)} · parcelas ${_brl(15000)}'),
        findsOneWidget,
      );
      expect(
        anywhere('parcela 5 de 10 · ainda comprometido ${_brl(90000)}'),
        findsOneWidget,
      );
      expect(anywhere('compras à vista nesta fatura'), findsWidgets);
      await scrollPhoneTo(tester, find.text('Alterar cartão'));
      expect(find.text('Alterar cartão'), findsOneWidget);
    });

    testWidgets('nenhum estado oferece o que o app não tem, e o pago é só '
        'texto', (tester) async {
      await openGallery(tester, page: GalleryDestination.statement);
      final texts = await _allStates(tester);

      for (final gone in const [
        'Reservado para a fatura',
        'Procurar o que falta',
        'Foi para o rotativo',
        'Parcelei a fatura',
      ]) {
        expect(texts.where((text) => text.contains(gone)), isEmpty);
      }
      expect(texts, contains('Paga: ${_brl(124000)}.'));
      expect(
        texts,
        contains('Pago ${_brl(40000)}. Em aberto: ${_brl(84000)}.'),
      );
      expect(texts, contains('Nenhuma compra neste cartão'));
    });
  });

  group('Dívidas', () {
    testWidgets('RN-540 a lista na ordem de quitação e o total só no pé', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.debts);

      expect(anywhere('Minhas dívidas'), findsWidgets);
      expect(
        anywhere(
          '1º · Parcelado · Devo ${_brl(339200)} · ${_brl(21200)} '
          'por mês',
        ),
        findsOneWidget,
      );
      expect(
        anywhere(
          'Quanto ainda devo, com as parcelas de cartão: '
          '${_brl(HomeLinks.owed)}',
        ),
        findsOneWidget,
      );
      expect(anywhere('Quitadas'), findsOneWidget);
      expect(anywhere('Cadastrar dívida'), findsOneWidget);
    });

    testWidgets('a web não cadastra, e a quitada fica no histórico', (
      tester,
    ) async {
      await openGallery(tester, page: GalleryDestination.debts);
      final texts = await _allStates(tester);

      expect(texts, contains('Quitada. Fica no histórico.'));
      for (final gone in const ['Sai por mês em dívidas', 'Já paguei']) {
        expect(texts.where((text) => text.contains(gone)), isEmpty);
      }

      await pickVariant(tester, 'Consulta pela web');
      expect(anywhere('Cadastrar dívida'), findsNothing);
    });
  });

  testWidgets('a cor da falta compara o Meu mês que não fecha', (tester) async {
    await _mount(tester, const ShortfallComparePage());

    expect(anywhere('Faltam para fechar outubro'), findsNWidgets(2));
  });
}
