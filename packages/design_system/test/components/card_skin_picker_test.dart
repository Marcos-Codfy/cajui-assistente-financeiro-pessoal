import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

Widget _narrow(CajuiCardSkin selected, {double textScale = 1}) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: SizedBox(
      width: 350,
      child: CajuiCardSkinPicker(selected: selected, onChanged: (_) {}),
    ),
  ),
);

/// Se a cor [label] está inteira dentro da faixa de 350 do meio da tela.
bool _onScreen(WidgetTester tester, String label) {
  final strip = tester.getRect(find.byType(CajuiCardSkinPicker));
  final tile = tester.getRect(find.bySemanticsLabel(label));
  return tile.left >= strip.left - 1 && tile.right <= strip.right + 1;
}

void main() {
  group('a escolha da cor do cartão', () {
    testWidgets('um quadradinho por cor, e o toque avisa o tom tocado', (
      tester,
    ) async {
      CajuiCardSkin? picked;
      await tester.pumpWidget(
        host(
          CajuiCardSkinPicker(
            selected: CajuiCardSkin.cajui,
            onChanged: (skin) => picked = skin,
          ),
        ),
      );

      for (final skin in CajuiCardSkin.values) {
        expect(find.bySemanticsLabel(skin.label), findsOneWidget);
      }
      final ipe = find.bySemanticsLabel('Ipê-roxo');
      await tester.ensureVisible(ipe);
      await tester.tap(ipe);

      expect(picked, CajuiCardSkin.ipeRoxo);
    });

    testWidgets('a escolhida leva o visto, e só ela', (tester) async {
      await tester.pumpWidget(
        host(
          CajuiCardSkinPicker(
            selected: CajuiCardSkin.buriti,
            onChanged: (_) {},
          ),
        ),
      );

      expect(find.byType(CajuiIcon), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Buriti')),
        isSemantics(isSelected: true, hasSelectedState: true),
      );
    });

    testWidgets(
      'depois do Cajuí vêm os bancos, com a marca e o nome, e só então '
      'as outras cores',
      (tester) async {
        final order = CajuiCardSkinPicker.order;
        expect(order.first, CajuiCardSkin.cajui);
        final others = order.skip(1);
        expect(others.first.isBank, isTrue);
        expect(
          others.skipWhile((skin) => skin.isBank).any((skin) => skin.isBank),
          isFalse,
        );
        expect(order.toSet(), CajuiCardSkin.values.toSet());

        await tester.pumpWidget(_narrow(CajuiCardSkin.cajui));
        expect(find.text('nu'), findsOneWidget);
        expect(find.text('Nubank'), findsOneWidget);
      },
    );

    testWidgets('abre com a escolhida à vista, e a escolha de fora também '
        'aparece', (tester) async {
      await tester.pumpWidget(_narrow(CajuiCardSkin.grafite));
      await tester.pump();
      expect(_onScreen(tester, 'Grafite'), isTrue);

      await tester.pumpWidget(_narrow(CajuiCardSkin.nubank));
      await tester.pump();
      expect(_onScreen(tester, 'Nubank'), isTrue);
      expect(_onScreen(tester, 'Grafite'), isFalse);
    });

    testWidgets('RNF-A11Y-04 a 200% de fonte nada estoura, e o alvo tem 48', (
      tester,
    ) async {
      await tester.pumpWidget(_narrow(CajuiCardSkin.inter, textScale: 2));

      expect(tester.takeException(), isNull);
      final tile = tester.getSize(find.bySemanticsLabel('Inter'));
      expect(tile.shortestSide, greaterThanOrEqualTo(48));
    });
  });
}
