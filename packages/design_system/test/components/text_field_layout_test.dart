import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

/// O texto no meio do campo e o botão dentro dele (07/12/2026): o dono viu
/// o texto colado no topo da caixa, e o microfone da Juju foi para dentro
/// do campo.
void main() {
  Future<void> pumpField(WidgetTester tester, {Widget? trailing}) =>
      tester.pumpWidget(
        host(
          Center(
            child: SizedBox(
              width: 320,
              child: CajuiTextField(
                label: 'Sua pergunta',
                hint: 'Quanto sobra neste mês?',
                trailing: trailing,
              ),
            ),
          ),
        ),
      );

  Rect box(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(CajuiTextField),
          matching: find.byType(AnimatedContainer),
        )
        .first,
  );

  testWidgets('o texto fica no meio da altura da caixa, e não no topo', (
    tester,
  ) async {
    await pumpField(tester);
    final field = box(tester);
    final text = tester.getRect(find.byType(EditableText));

    expect(text.center.dy, closeTo(field.center.dy, 2));
  });

  testWidgets('o botão fica dentro da caixa, à direita, centrado com o '
      'texto', (tester) async {
    await pumpField(
      tester,
      trailing: CajuiIconButton(
        icon: CajuiIconData.microphone,
        semanticLabel: 'Ditar a pergunta',
        onPressed: () {},
      ),
    );
    final field = box(tester);
    final mic = tester.getRect(find.byType(CajuiIconButton));
    final text = tester.getRect(find.byType(EditableText));

    expect(field.contains(mic.center), isTrue);
    expect(mic.left, greaterThan(text.right - 1));
    expect(mic.center.dy, closeTo(text.center.dy, 2));
  });

  testWidgets('tocar na caixa, fora da linha do texto, já foca o campo', (
    tester,
  ) async {
    await pumpField(tester);
    final field = box(tester);

    await tester.tapAt(Offset(field.left + 24, field.top + 6));
    await tester.pump();

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.focusNode.hasFocus, isTrue);
  });
}
