import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/host.dart';

/// Uma imagem que não abre: bytes que não são imagem nenhuma.
final _broken = MemoryImage(Uint8List.fromList([1, 2, 3]));

/// O menor PNG que existe: um ponto transparente.
final _dot = MemoryImage(
  Uint8List.fromList([
    ...[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0x0D],
    ...[0x49, 0x48, 0x44, 0x52, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0],
    ...[0x1F, 0x15, 0xC4, 0x89, 0, 0, 0, 0x0A, 0x49, 0x44, 0x41, 0x54],
    ...[0x78, 0x9C, 0x63, 0, 1, 0, 0, 5, 0, 1, 0x0D, 0x0A, 0x2D, 0xB4],
    ...[0, 0, 0, 0, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82],
  ]),
);

Future<void> _load(WidgetTester tester, ImageProvider image) async {
  await tester.runAsync(() async {
    final context = tester.element(find.byType(CajuiBankMark));
    await precacheImage(image, context, onError: (_, _) {});
  });
  await tester.pump();
}

void main() {
  testWidgets('sem logo, mostra as iniciais', (tester) async {
    await tester.pumpWidget(
      host(const CajuiBankMark(skin: CajuiCardSkin.nubank)),
    );

    expect(find.text('nu'), findsOneWidget);
  });

  testWidgets('cor que não é de banco mostra o ícone de cartão', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const CajuiBankMark(skin: CajuiCardSkin.pequi)),
    );

    expect(find.byType(CajuiIcon), findsOneWidget);
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('o logo que falha volta às iniciais', (tester) async {
    await tester.pumpWidget(
      host(CajuiBankMark(skin: CajuiCardSkin.inter, logo: _broken)),
    );
    await _load(tester, _broken);

    expect(tester.takeException(), isNull);
    expect(find.text('in'), findsOneWidget);
  });

  testWidgets('o logo que abre toma o lugar das iniciais', (tester) async {
    await tester.pumpWidget(
      host(CajuiBankMark(skin: CajuiCardSkin.inter, logo: _dot)),
    );
    await _load(tester, _dot);

    expect(find.text('in'), findsNothing);
    expect(find.byType(RawImage), findsOneWidget);
  });

  testWidgets('calada por padrão; com nome, vira imagem para o leitor', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const Column(
          children: [
            CajuiBankMark(skin: CajuiCardSkin.xp),
            CajuiBankMark(skin: CajuiCardSkin.btg, semanticLabel: 'BTG'),
          ],
        ),
      ),
    );

    expect(find.bySemanticsLabel('xp'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('BTG')),
      isSemantics(isImage: true),
    );
  });

  testWidgets('no cartão em 3D, só banco leva a marca', (tester) async {
    Widget card(CajuiCardSkin skin) => host(
      SizedBox(
        width: 328,
        child: CajuiCreditCard3D(
          name: 'Cartão com um nome que não acaba nunca mais',
          detail: 'fecha dia 25 · vence dia 5',
          usedCents: 1000,
          limitCents: 200000,
          skin: skin,
        ),
      ),
    );
    await tester.pumpWidget(card(CajuiCardSkin.bancoDoBrasil));
    expect(find.text('bb'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(card(CajuiCardSkin.folha));
    expect(find.byType(CajuiBankMark), findsNothing);
  });
}
