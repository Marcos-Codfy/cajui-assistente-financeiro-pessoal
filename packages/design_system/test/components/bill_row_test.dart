import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

Widget _row({
  CajuiBillStatus status = CajuiBillStatus.open,
  String? action = 'Paguei',
  VoidCallback? onAction,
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
    ),
  ),
);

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
}
