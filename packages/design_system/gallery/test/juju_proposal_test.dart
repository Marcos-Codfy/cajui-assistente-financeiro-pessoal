import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/shell/gallery_destination.dart';

import 'support/gallery_harness.dart';

CajuiProposalCard _card(WidgetTester tester) =>
    tester.widget(find.byType(CajuiProposalCard, skipOffstage: false));

void main() {
  testWidgets('"Guardar" grava uma vez: o cartão vira registro, com o '
      'Desfazer embaixo', (tester) async {
    await openGallery(tester, page: GalleryDestination.assistant);
    await pickVariant(tester, 'Confirmar antes de guardar');
    expect(anywhere('Desfazer'), findsNothing);

    await tapVisible(tester, anywhere('Guardar'));

    expect(_card(tester).onConfirm, isNull);
    expect(_card(tester).onCancel, isNull);
    expect(anywhere('Desfazer'), findsOneWidget);
  });

  testWidgets('"Corrigir" não grava nada nem oferece desfazer', (tester) async {
    await openGallery(tester, page: GalleryDestination.assistant);
    await pickVariant(tester, 'Confirmar antes de apagar');
    expect(_card(tester).isDestructive, isTrue);

    await tapVisible(tester, anywhere('Corrigir'));

    expect(anywhere('Não guardei nada. O que eu mudo?'), findsOneWidget);
    expect(anywhere('Desfazer'), findsNothing);
  });
}
