import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

void main() {
  Widget chip({VoidCallback? onPressed, double scale = 1}) => host(
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: SizedBox(
        width: 120,
        child: Center(
          child: CajuiPickerChip(
            label: 'Um nome bem comprido',
            semanticLabel: 'Modelo: nome. Trocar',
            onPressed: onPressed,
          ),
        ),
      ),
    ),
  );

  testWidgets('a pílula abre a lista e tem 48 de altura para o dedo', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(chip(onPressed: () => taps++));
    final size = tester.getSize(find.byType(CajuiPickerChip));
    expect(size.height, greaterThanOrEqualTo(CajuiSpacing.touchTarget));
    await tester.tap(find.bySemanticsLabel('Modelo: nome. Trocar'));
    expect(taps, 1);
  });

  testWidgets('com fonte a 200% e nome longo, corta em vez de estourar', (
    tester,
  ) async {
    await tester.pumpWidget(chip(onPressed: () {}, scale: 2));
    expect(tester.takeException(), isNull);
  });

  group('a contagem no botão de ícone', () {
    Widget button(int count) => host(
      CajuiIconButton(
        icon: CajuiIconData.bell,
        semanticLabel: 'Avisos',
        badge: count,
        onPressed: () {},
      ),
    );

    testWidgets('com zero, nada aparece', (tester) async {
      await tester.pumpWidget(button(0));
      expect(find.text('0'), findsNothing);
    });

    testWidgets('acima de nove, diz 9+ e não muda o tamanho do botão', (
      tester,
    ) async {
      await tester.pumpWidget(button(0));
      final before = tester.getSize(find.byType(CajuiIconButton));
      await tester.pumpWidget(button(12));
      expect(find.text('9+'), findsOneWidget);
      expect(tester.getSize(find.byType(CajuiIconButton)), before);
    });
  });
}
