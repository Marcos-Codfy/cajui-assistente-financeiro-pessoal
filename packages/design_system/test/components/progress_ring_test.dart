import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

double _shown(WidgetTester tester) {
  final painter =
      tester
              .widgetList<CustomPaint>(
                find.descendant(
                  of: find.byType(CajuiProgressRing),
                  matching: find.byType(CustomPaint),
                ),
              )
              .first
              .painter!
          as dynamic;
  // O pintor é interno; o teste lê dele só a parte desenhada.
  // ignore: avoid_dynamic_calls
  return painter.share as double;
}

void main() {
  testWidgets('avança de 6 para 7 animando, e chega no lugar certo', (
    tester,
  ) async {
    await tester.pumpWidget(host(const CajuiProgressRing(done: 6, total: 10)));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(0.6, 0.001));
    expect(find.text('6 de 10'), findsOneWidget);

    await tester.pumpWidget(host(const CajuiProgressRing(done: 7, total: 10)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_shown(tester), inExclusiveRange(0.6, 0.7));
    await tester.pumpAndSettle();
    expect(_shown(tester), closeTo(0.7, 0.001));
  });

  testWidgets('total zero, negativo ou pago a mais não quebra', (tester) async {
    for (final (done, total, text) in [
      (0, 0, '0 de 0'),
      (3, 0, '0 de 0'),
      (-2, 10, '0 de 10'),
      (12, 10, '10 de 10'),
      (1, -5, '0 de 0'),
    ]) {
      await tester.pumpWidget(
        host(CajuiProgressRing(done: done, total: total)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(text), findsOneWidget);
      expect(_shown(tester), inInclusiveRange(0, 1));
    }
  });

  testWidgets('RNF-A11Y-07 no movimento reduzido já aparece no fim', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const CajuiProgressRing(done: 5, total: 10),
        theme: CajuiThemeData.light(motionLevel: MotionLevel.reduced),
      ),
    );
    await tester.pump();

    expect(_shown(tester), closeTo(0.5, 0.001));
  });

  testWidgets('RNF-A11Y-04 a 200% de fonte o miolo cabe no furo', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: CajuiProgressRing(
            done: 6,
            total: 10,
            size: 120,
            semanticLabel: '6 de 10 parcelas pagas',
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('6 de 10 parcelas pagas'), findsOneWidget);
    final text = tester.getRect(find.text('6 de 10'));
    expect(text.width, lessThanOrEqualTo(120 * 0.8));
  });
}
