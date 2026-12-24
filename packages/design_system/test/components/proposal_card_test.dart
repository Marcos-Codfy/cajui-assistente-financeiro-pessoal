import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

/// Num telefone estreito, com a letra em [scale].
Widget _phone(Widget child, double scale) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: SizedBox(width: 300, child: SingleChildScrollView(child: child)),
  ),
);

Widget _card({
  VoidCallback? onConfirm,
  VoidCallback? onCancel,
  String buy = 'TV',
  bool destructive = false,
  double textScale = 1,
  List<({String label, String value})>? rows,
}) => _phone(
  CajuiProposalCard(
    title: 'Entendi assim',
    rows:
        rows ??
        [(label: 'Compra', value: buy), (label: 'Parcela', value: '4 de 10')],
    confirmLabel: destructive ? 'Apagar' : 'Guardar',
    onConfirm: onConfirm,
    cancelLabel: 'Corrigir',
    onCancel: onCancel,
    isDestructive: destructive,
  ),
  textScale,
);

void main() {
  testWidgets('toque duplo em Guardar guarda uma vez só', (tester) async {
    var saved = 0;
    await tester.pumpWidget(_card(onConfirm: () => saved++, onCancel: () {}));

    await tester.tap(find.text('Guardar'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(saved, 1);
  });

  testWidgets('guardar e logo corrigir não responde duas vezes', (
    tester,
  ) async {
    final answers = <String>[];
    await tester.pumpWidget(
      _card(
        onConfirm: () => answers.add('sim'),
        onCancel: () => answers.add('não'),
      ),
    );

    await tester.tap(find.text('Corrigir'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('Guardar'));

    expect(answers, ['não']);
  });

  testWidgets('se guardar falhou, dá para tentar de novo depois', (
    tester,
  ) async {
    var tries = 0;
    await tester.pumpWidget(_card(onConfirm: () => tries++, onCancel: () {}));

    await tester.tap(find.text('Guardar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Guardar'));

    expect(tries, 2);
  });

  testWidgets('já respondida, os dois botões ficam desligados', (tester) async {
    await tester.pumpWidget(_card());

    for (final label in ['Guardar', 'Corrigir']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
    }
  });

  testWidgets('apagar usa o botão destrutivo', (tester) async {
    await tester.pumpWidget(
      _card(destructive: true, onConfirm: () {}, onCancel: () {}),
    );

    final button = tester.widget<CajuiButton>(
      find.widgetWithText(CajuiButton, 'Apagar'),
    );
    expect(button.variant, CajuiButtonVariant.destructive);
  });

  testWidgets('nome gigante e fonte a 200% quebram linha, sem estourar nem '
      'cortar', (tester) async {
    const long =
        'Televisão de 50 polegadas com suporte de parede e garantia estendida';
    await tester.pumpWidget(
      _card(buy: long, textScale: 2, onConfirm: () {}, onCancel: () {}),
    );

    expect(tester.takeException(), isNull);
    expect(find.text(long), findsOneWidget);
    final confirm = tester.getRect(find.text('Guardar'));
    final cancel = tester.getRect(find.text('Corrigir'));
    expect(cancel.top, greaterThan(confirm.bottom));
  });

  testWidgets('sem nenhuma linha ainda desenha a pergunta', (tester) async {
    await tester.pumpWidget(_card(rows: const [], onConfirm: () {}));

    expect(tester.takeException(), isNull);
    expect(find.text('Entendi assim'), findsOneWidget);
  });
}
