import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

const _slices = [
  CajuiRingSlice(
    label: 'Contas fixas',
    cents: 150000,
    color: Color(0xFF5F4E44),
  ),
  CajuiRingSlice(label: 'Assinaturas', cents: 0, color: Color(0xFF8E2F7A)),
  CajuiRingSlice(label: 'Dia a dia', cents: 50000, color: Color(0xFFD5411E)),
];

const _brown = Color(0xFF5F4E44);

final Finder _ring = find
    .descendant(
      of: find.byType(CajuiRingChart),
      matching: find.byType(CustomPaint),
    )
    .first;

Finder _inRing(String text) =>
    find.descendant(of: _ring, matching: find.text(text));

/// As três fatias do teste, com [note] na primeira.
List<CajuiRingSlice> _noted(String? note) => [
  CajuiRingSlice(
    label: 'Contas fixas',
    cents: 150000,
    color: _brown,
    note: note,
  ),
  ..._slices.skip(1),
];

Widget _chart({
  List<CajuiRingSlice>? slices,
  int? selected,
  ValueChanged<int?>? onSelected,
  int? shareOf,
  String? note,
  double textScale = 1,
}) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: CajuiRingChart(
          slices: slices ?? _noted(note),
          total: 200000,
          centerLabel: 'Saiu no mês',
          selected: selected,
          onSelected: onSelected,
          shareOf: shareOf,
        ),
      ),
    ),
  ),
);

void main() {
  group('o anel de para onde foi o dinheiro', () {
    testWidgets('a legenda diz nome, valor e parte de cada fatia, e fatia '
        'zerada não aparece', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 360,
            child: CajuiRingChart(
              slices: _slices,
              total: 200000,
              centerLabel: 'Saiu no mês',
            ),
          ),
        ),
      );

      expect(find.text('Contas fixas · 75%'), findsOneWidget);
      expect(find.text('Dia a dia · 25%'), findsOneWidget);
      expect(find.textContaining('Assinaturas'), findsNothing);
      expect(find.text('Saiu no mês'), findsOneWidget);
    });

    testWidgets('tocar a legenda, ou a fatia no anel, escolhe', (tester) async {
      final picked = <int?>[];
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 360,
            child: CajuiRingChart(
              slices: _slices,
              total: 200000,
              centerLabel: 'Saiu no mês',
              onSelected: picked.add,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Dia a dia · 25%'));
      // O alto à direita do anel é o começo: as contas fixas (75%).
      final ring = tester.getTopLeft(find.byType(CustomPaint).first);
      await tester.tapAt(ring + const Offset(170, 60));

      expect(picked, [2, 0]);
    });

    testWidgets(
      'com uma fatia escolhida, o meio diz nome, parte e valor dela',
      (tester) async {
        await tester.pumpWidget(_chart(selected: 2));
        await tester.pumpAndSettle();

        expect(_inRing('Dia a dia'), findsOneWidget);
        expect(_inRing('25%'), findsOneWidget);
        expect(_inRing('Saiu no mês'), findsNothing);
      },
    );

    testWidgets('tocar de novo a escolhida desfaz: na legenda, na fatia e no '
        'furo', (tester) async {
      final picked = <int?>[];
      await tester.pumpWidget(_chart(selected: 0, onSelected: picked.add));

      await tester.tap(find.text('Contas fixas · 75%'));
      final ring = tester.getTopLeft(_ring);
      await tester.tapAt(ring + const Offset(180, 70));
      await tester.tapAt(tester.getCenter(_ring));

      expect(picked, [null, null, null]);
    });

    testWidgets('sem fatia escolhida, o furo não escolhe nada', (tester) async {
      final picked = <int?>[];
      await tester.pumpWidget(_chart(onSelected: picked.add));

      await tester.tapAt(tester.getCenter(_ring));

      expect(picked, isEmpty);
    });

    testWidgets('a porcentagem pode ser do que entrou, e a nota aparece', (
      tester,
    ) async {
      await tester.pumpWidget(_chart(shareOf: 400000, note: 'novembro: 40%'));

      expect(find.text('Contas fixas · 38%'), findsOneWidget);
      expect(find.text('novembro: 40%'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('38%, novembro: 40%')), findsWidgets);
    });

    testWidgets('sem fatias, tudo zerado ou base zero não quebra', (
      tester,
    ) async {
      const zero = CajuiRingSlice(label: 'Nada', cents: 0, color: _brown);
      for (final slices in [
        const <CajuiRingSlice>[],
        const [zero],
      ]) {
        final picked = <int?>[];
        await tester.pumpWidget(
          _chart(slices: slices, selected: 0, onSelected: picked.add),
        );
        await tester.tapAt(tester.getTopLeft(_ring) + const Offset(180, 70));
        expect(tester.takeException(), isNull);
        expect(picked, isEmpty);
        expect(_inRing('Saiu no mês'), findsOneWidget);
      }
      await tester.pumpWidget(_chart(shareOf: 0));
      expect(find.text('Contas fixas · 0%'), findsOneWidget);
    });

    testWidgets('a escolhida que zerou deixa de valer', (tester) async {
      await tester.pumpWidget(_chart(selected: 1));
      await tester.pumpWidget(_chart(selected: 9));

      expect(tester.takeException(), isNull);
      expect(_inRing('Saiu no mês'), findsOneWidget);
    });

    testWidgets('o que é pouco mas existe não vira 0%', (tester) async {
      await tester.pumpWidget(
        _chart(
          slices: const [
            CajuiRingSlice(label: 'Aluguel', cents: 999000, color: _brown),
            CajuiRingSlice(label: 'Bala', cents: 100, color: _brown),
          ],
        ),
      );

      expect(find.text('Bala · <1%'), findsOneWidget);
    });

    testWidgets('RNF-A11Y-10 pelo teclado, Enter na legenda escolhe', (
      tester,
    ) async {
      final picked = <int?>[];
      await tester.pumpWidget(_chart(onSelected: picked.add));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);

      expect(picked, [0]);
    });

    testWidgets('RNF-A11Y-04 nome gigante a 200% cabe no furo', (tester) async {
      await tester.pumpWidget(
        _chart(
          selected: 0,
          textScale: 2,
          slices: const [
            CajuiRingSlice(
              label: 'Contas fixas da casa e do sítio da família inteira',
              cents: 1234567890,
              color: _brown,
              note: 'uma nota também comprida, que precisa quebrar linha',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
