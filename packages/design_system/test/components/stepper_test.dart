import 'package:design_system/design_system.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

const _more = 'Aumentar: Parcelas';
const _less = 'Diminuir: Parcelas';

/// O contador dentro de quem guarda o número, como numa tela de verdade.
class _Form extends StatefulWidget {
  const new({required this.start, required this.seen, this.textScale = 1});

  final int start;
  final List<int> seen;
  final double textScale;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late int _value = widget.start;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(widget.textScale)),
    child: SizedBox(
      width: 320,
      child: CajuiStepper(
        label: 'Parcelas',
        helper: '3 já foram pagas',
        value: _value,
        min: 1,
        max: 40,
        onChanged: (value) {
          widget.seen.add(value);
          setState(() => _value = value);
        },
      ),
    ),
  );
}

void main() {
  testWidgets('um toque é um passo', (tester) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 5, seen: seen)));

    await tester.tap(find.bySemanticsLabel(_more));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(_less));
    await tester.pump();

    expect(seen, [6, 5]);
  });

  testWidgets('dois toques rápidos são dois passos, sem perder nenhum', (
    tester,
  ) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 5, seen: seen)));

    await tester.tap(find.bySemanticsLabel(_more));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.bySemanticsLabel(_more));
    await tester.pump();

    expect(seen, [6, 7]);
  });

  testWidgets('segurar corre cada vez mais depressa, e soltar não conta mais '
      'um', (tester) async {
    final seen = <int>[];
    final feedback = RecordingFeedback();
    await tester.pumpWidget(
      host(_Form(start: 1, seen: seen), feedback: feedback),
    );

    final finger = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel(_more)),
    );
    Future<int> during(int steps) async {
      final before = seen.length;
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      return seen.length - before;
    }

    expect(await during(40), 0, reason: 'a espera do toque comum');
    final slow = await during(60);
    final fast = await during(60);
    expect(fast, greaterThan(slow));

    final reached = seen.last;
    await finger.up();
    await during(60);
    expect(seen.last, reached);
    expect(feedback.calls.toSet(), {'stepped', 'tap'});

    // O toque seguinte volta a valer um passo.
    await tester.tap(find.bySemanticsLabel(_more));
    expect(seen.last, reached + 1);
  });

  testWidgets('arrastar para rolar a tela não faz o número correr', (
    tester,
  ) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 5, seen: seen)));

    final finger = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel(_more)),
    );
    await finger.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(seconds: 2));
    await finger.up();

    expect(seen, isEmpty);
  });

  testWidgets('no limite o botão desliga, e segurar para sozinho', (
    tester,
  ) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 39, seen: seen)));

    final finger = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel(_more)),
    );
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await finger.up();
    await tester.pump();

    expect(seen, [40]);
    expect(
      tester.getSemantics(find.bySemanticsLabel(_more)),
      isSemantics(hasEnabledState: true, isEnabled: false),
    );
  });

  testWidgets('número fora da faixa volta para dentro no primeiro toque', (
    tester,
  ) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 60, seen: seen)));

    await tester.tap(find.bySemanticsLabel(_less));

    expect(seen, [40]);
  });

  testWidgets('RNF-A11Y-10 o leitor de tela aumenta e diminui pelo número', (
    tester,
  ) async {
    final seen = <int>[];
    await tester.pumpWidget(host(_Form(start: 1, seen: seen)));

    final node = tester.getSemantics(
      find.bySemanticsLabel('Parcelas, 3 já foram pagas'),
    );
    expect(node, isSemantics(value: '1', increasedValue: '2'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.decrease), false);

    node.owner!.performAction(node.id, SemanticsAction.increase);
    expect(seen, [2]);
  });

  testWidgets('RNF-A11Y-04 a 200% de fonte não estoura', (tester) async {
    await tester.pumpWidget(
      host(const _Form(start: 9, seen: [], textScale: 2)),
    );

    expect(tester.takeException(), isNull);
    final button = tester.getSize(find.bySemanticsLabel(_more));
    expect(button.shortestSide, greaterThanOrEqualTo(48));
  });
}
