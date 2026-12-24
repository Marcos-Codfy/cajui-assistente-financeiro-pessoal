import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

Widget _row({
  CajuiBillStatus status = CajuiBillStatus.open,
  String? action = 'Paguei',
  VoidCallback? onAction,
  VoidCallback? onPressed,
  CajuiThemeData? theme,
}) => host(
  SizedBox(
    width: 360,
    child: CajuiBillRow(
      title: 'Aluguel',
      subtitle: 'vence dia 10',
      cents: 100000,
      status: status,
      actionLabel: action,
      onAction: onAction,
      onPressed: onPressed,
    ),
  ),
  theme: theme,
);

/// O tamanho do selo na tela, com o pulo aplicado.
double _seal(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(CajuiBillRow),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .entry(0, 0);

void main() {
  testWidgets('o toque em "Paguei" chama a ação uma vez', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_row(onAction: () => taps++));

    await tester.tap(find.text('Paguei'));
    await tester.pump(const Duration(seconds: 1));

    expect(taps, 1);
  });

  testWidgets('só a conta paga ganha o "certo"', (tester) async {
    await tester.pumpWidget(_row());
    expect(find.byType(CajuiIcon), findsNothing);

    await tester.pumpWidget(_row(status: CajuiBillStatus.paid));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CajuiIcon), findsOneWidget);
  });

  testWidgets('sem ação, não há botão', (tester) async {
    await tester.pumpWidget(_row(action: null));

    expect(find.byType(CajuiButton), findsNothing);
  });

  testWidgets('tocar no corpo abre o detalhe; o botão só paga', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      _row(
        onAction: () => calls.add('pagar'),
        onPressed: () => calls.add('abrir'),
      ),
    );

    await tester.tap(find.text('Aluguel'));
    await tester.tap(find.text('Paguei'));

    expect(calls, ['abrir', 'pagar']);
    expect(
      find.bySemanticsLabel(
        'Aluguel, ${BrlFormatter.format(100000)}, vence dia 10',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ao pagar, o selo pula e volta ao tamanho', (tester) async {
    await tester.pumpWidget(_row());
    await tester.pumpWidget(_row(status: CajuiBillStatus.paid));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_seal(tester), greaterThan(1.05));

    await tester.pump(const Duration(seconds: 1));
    expect(_seal(tester), closeTo(1, 0.001));
  });

  testWidgets('a conta que já chega paga não pula, nem no movimento reduzido', (
    tester,
  ) async {
    await tester.pumpWidget(_row(status: CajuiBillStatus.paid));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_seal(tester), closeTo(1, 0.001));

    final still = CajuiThemeData.light(motionLevel: MotionLevel.reduced);
    await tester.pumpWidget(_row(theme: still));
    await tester.pumpWidget(_row(status: CajuiBillStatus.paid, theme: still));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_seal(tester), closeTo(1, 0.001));
    expect(find.byType(CajuiIcon), findsOneWidget);
  });
}
