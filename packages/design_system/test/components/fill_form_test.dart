import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

Widget _phone(Widget child, {double scale = 1}) => host(
  MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: SizedBox(width: 300, child: SingleChildScrollView(child: child)),
  ),
);

const _fields = [
  CajuiFillField(id: 'name', label: 'Nome', value: 'Jabuti', isWide: true),
  CajuiFillField(id: 'closes', label: 'Fechamento', value: 'dia 3'),
  CajuiFillField(id: 'due', label: 'Vencimento', isMissing: true),
  CajuiFillField(id: 'limit', label: 'Limite'),
];

Widget _form({
  ValueChanged<String>? onField,
  VoidCallback? onConfirm,
  String? open,
  Widget? editor,
}) => CajuiFillForm(
  title: 'Cartão novo',
  fields: _fields,
  openField: open,
  onField: onField,
  editor: editor,
  confirmLabel: 'Guardar',
  onConfirm: onConfirm,
  cancelLabel: 'Agora não',
  onCancel: () {},
);

void main() {
  testWidgets('RN-1202 · o que falta pede para escolher, e o opcional não '
      'cobra', (tester) async {
    await tester.pumpWidget(_phone(_form(onField: (_) {})));

    expect(find.text('Escolher'), findsOneWidget);
    expect(find.text('Se quiser'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Vencimento, falta preencher'),
      findsOneWidget,
    );
  });

  testWidgets('RN-1202 · o toque diz qual campo, e o preenchimento abre no '
      'mesmo cartão', (tester) async {
    final touched = <String>[];
    await tester.pumpWidget(_phone(_form(onField: touched.add)));
    await tester.tap(find.text('Vencimento'));
    expect(touched, ['due']);

    final days = <int>[];
    await tester.pumpWidget(
      _phone(
        _form(
          onField: touched.add,
          open: 'due',
          editor: CajuiDayGrid(
            semanticLabel: 'Vencimento',
            onSelected: days.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('31'));
    await tester.tap(find.text('31'));
    expect(days, [31]);
    expect(find.text('32'), findsNothing);
  });

  testWidgets('RN-1202 · faltando um dado, "Guardar" não responde', (
    tester,
  ) async {
    var saved = 0;
    await tester.pumpWidget(_phone(_form()));
    await tester.tap(find.text('Guardar'));
    await tester.pumpWidget(_phone(_form(onConfirm: () => saved++)));
    await tester.tap(find.text('Guardar'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('Guardar'));

    expect(saved, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('RNF-A11Y · com a letra em 200% nada estoura', (tester) async {
    await tester.pumpWidget(
      _phone(
        Column(
          children: [
            _form(onField: (_) {}),
            CajuiDayGrid(semanticLabel: 'Dia', onSelected: (_) {}),
            const CajuiVersusBar(
              label: 'Alimentação fora de casa',
              cents: 123456,
              beforeCents: 100000,
              max: 123456,
              note: r'R$ 234,56 a mais que no mês passado',
            ),
            CajuiReportCover(
              title: 'Relatório de setembro',
              headline: r'Gastei R$ 1.234,56',
              bars: const [1, .5, 0],
              actionLabel: 'Abrir o relatório',
              onPressed: () {},
            ),
          ],
        ),
        scale: 2,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('RN-1204 · o item da lista abre a própria ficha', (tester) async {
    var open = false;
    await tester.pumpWidget(
      _phone(
        StatefulBuilder(
          builder: (context, set) => CajuiBatchRow(
            title: 'Arara',
            subtitle: 'falta o vencimento',
            isReady: false,
            isOpen: open,
            onPressed: () => set(() => open = !open),
            child: const Text('a ficha'),
          ),
        ),
      ),
    );
    expect(find.text('a ficha'), findsNothing);

    await tester.tap(find.text('Arara'));
    await tester.pumpAndSettle();
    expect(find.text('a ficha'), findsOneWidget);

    await tester.tap(find.text('Arara'));
    await tester.pumpAndSettle();
    expect(find.text('a ficha'), findsNothing);
  });

  testWidgets('RN-862 · a comparação é lida em palavras', (tester) async {
    await tester.pumpWidget(
      _phone(
        const CajuiVersusBar(
          label: 'Mercado',
          cents: 5000,
          beforeCents: 0,
          max: 0,
          note: 'Sem gasto antes',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Mercado, .*Sem gasto antes')),
      findsOneWidget,
    );
  });
}
