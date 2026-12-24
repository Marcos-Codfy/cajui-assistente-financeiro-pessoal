import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

Widget _toast({
  String message = 'Conta paga',
  VoidCallback? onAction,
  VoidCallback? onDismiss,
  Duration? duration,
  double textScale = 1,
  CajuiThemeData? theme,
}) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: SizedBox(
      width: 340,
      child: CajuiToast(
        message: message,
        actionLabel: 'Desfazer',
        onAction: onAction ?? () {},
        onDismiss: onDismiss,
        duration: duration,
      ),
    ),
  ),
  theme: theme,
);

double _line(WidgetTester tester) => tester
    .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
    .widthFactor!;

void main() {
  testWidgets('desfazer e fechar avisam, cada um o seu', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      _toast(
        onAction: () => calls.add('desfazer'),
        onDismiss: () => calls.add('fechar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Desfazer'));
    await tester.tap(find.bySemanticsLabel('Fechar aviso'));

    expect(calls, ['desfazer', 'fechar']);
  });

  testWidgets('o fio mostra o tempo que resta, e o aviso não some sozinho', (
    tester,
  ) async {
    await tester.pumpWidget(_toast(duration: const Duration(seconds: 2)));
    await tester.pump(const Duration(seconds: 1));
    expect(_line(tester), closeTo(0.5, 0.02));

    await tester.pump(const Duration(seconds: 5));
    expect(_line(tester), 0);
    expect(find.text('Conta paga'), findsOneWidget);
  });

  testWidgets('mensagem nova recomeça o fio', (tester) async {
    await tester.pumpWidget(_toast(duration: const Duration(seconds: 2)));
    await tester.pump(const Duration(milliseconds: 1500));

    await tester.pumpWidget(
      _toast(message: 'Compra apagada', duration: const Duration(seconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(_line(tester), greaterThan(0.9));
  });

  testWidgets('RNF-A11Y-07 no movimento reduzido não há fio correndo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _toast(theme: CajuiThemeData.light(motionLevel: MotionLevel.reduced)),
    );

    expect(find.byType(FractionallySizedBox), findsNothing);
  });

  testWidgets('o leitor de tela anuncia o aviso', (tester) async {
    await tester.pumpWidget(_toast());
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      tester.getSemantics(find.byType(CajuiToast)),
      isSemantics(isLiveRegion: true),
    );
  });

  testWidgets('RNF-A11Y-04 mensagem comprida a 200% não estoura', (
    tester,
  ) async {
    await tester.pumpWidget(
      _toast(
        message: 'Paguei a parcela do conserto do carro e o saldo mudou',
        textScale: 2,
        onDismiss: () {},
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
  });
}
