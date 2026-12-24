import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

const _options = <({String? id, String label})>[
  (id: 'pix', label: 'Pix ou débito'),
  (id: 'ipe', label: 'Cartão Ipê'),
  (id: null, label: 'Não sei'),
];

Widget _row(
  String? selected,
  List<String?> picked, {
  double textScale = 1,
  double width = 340,
  List<({String? id, String label})> options = _options,
}) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: SizedBox(
      width: width,
      child: CajuiChipRow<String?>(
        semanticLabel: 'Como pagou',
        options: options,
        selected: selected,
        onSelected: picked.add,
      ),
    ),
  ),
);

void main() {
  testWidgets('avisa a opção tocada, inclusive a de id nulo', (tester) async {
    final picked = <String?>[];
    await tester.pumpWidget(_row('pix', picked));

    await tester.tap(find.text('Cartão Ipê'));
    await tester.tap(find.text('Não sei'));

    expect(picked, ['ipe', null]);
  });

  testWidgets('tocar a que já está marcada não avisa nem desmarca', (
    tester,
  ) async {
    final picked = <String?>[];
    await tester.pumpWidget(_row('pix', picked));

    await tester.tap(find.text('Pix ou débito'));

    expect(picked, isEmpty);
  });

  testWidgets('o leitor ouve o grupo e "selecionado" em uma só', (
    tester,
  ) async {
    await tester.pumpWidget(_row('ipe', []));

    expect(find.bySemanticsLabel('Como pagou'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Cartão Ipê')),
      isSemantics(hasSelectedState: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pix ou débito')),
      isSemantics(hasSelectedState: true, isSelected: false),
    );
  });

  testWidgets('RNF-A11Y-04 quebra linha a 200%, sem estourar', (tester) async {
    await tester.pumpWidget(_row('pix', [], textScale: 2, width: 260));

    expect(tester.takeException(), isNull);
    final first = tester.getRect(find.text('Pix ou débito'));
    final last = tester.getRect(find.text('Não sei'));
    expect(last.top, greaterThan(first.bottom));
  });

  testWidgets('sem opção nenhuma, não quebra', (tester) async {
    await tester.pumpWidget(_row('pix', [], options: const []));

    expect(tester.takeException(), isNull);
  });
}
