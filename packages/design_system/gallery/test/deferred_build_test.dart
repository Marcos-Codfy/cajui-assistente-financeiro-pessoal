import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/shell/deferred_build.dart';

Widget _row(int count, {int skip = -1}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Column(
    children: [
      for (var index = 0; index < count; index++)
        if (index != skip)
          DeferredBuild(
            key: ValueKey(index),
            builder: (_) => Text('tela $index'),
            placeholder: Text('fundo $index'),
          ),
    ],
  ),
);

void main() {
  testWidgets('as telas caras entram uma por quadro, na ordem, e o fundo '
      'aparece até a vez de cada uma', (tester) async {
    await tester.pumpWidget(_row(3));

    expect(find.textContaining('tela'), findsNothing);
    expect(find.textContaining('fundo'), findsNWidgets(3));

    await tester.pump();
    expect(find.text('tela 0'), findsOneWidget);
    expect(find.text('fundo 1'), findsOneWidget);
    expect(find.text('fundo 2'), findsOneWidget);

    await tester.pump();
    expect(find.text('tela 1'), findsOneWidget);
    expect(find.text('fundo 2'), findsOneWidget);

    await tester.pump();
    expect(find.textContaining('tela'), findsNWidgets(3));
  });

  testWidgets('quem saiu da tela antes da vez não trava a fila', (
    tester,
  ) async {
    await tester.pumpWidget(_row(3));
    // A do meio sai antes de ser montada (a fileira rolou para longe).
    await tester.pumpWidget(_row(3, skip: 1));

    await tester.pump();
    await tester.pump();

    expect(find.text('tela 0'), findsOneWidget);
    expect(find.text('tela 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
