import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/app/gallery_app.dart';
import 'package:gallery/src/shell/gallery_destination.dart';
import 'package:gallery/src/shell/gallery_nav.dart';

import 'support/gallery_harness.dart' show reveal;

/// Tocador mudo: o teste não tem dispositivo de áudio.
class _MutePlayer implements SoundPlayer {
  @override
  Future<void> preload() async {}

  @override
  void play(CajuiSound sound, {required double volume, required double rate}) {}

  @override
  Future<void> dispose() async {}
}

const _phone = Size(390, 844);

Future<void> _open(WidgetTester tester, GalleryDestination page) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GalleryApp(player: _MutePlayer()));
  await tester.tap(find.widgetWithText(CajuiButton, 'Páginas'));
  await tester.pumpAndSettle();
  final item = find.descendant(
    of: find.byType(GalleryNav),
    matching: find.text(page.title),
  );
  await tester.ensureVisible(item);
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  await tester.pumpAndSettle();
  await tester.tap(target);
}

void main() {
  testWidgets('o carrossel diz a página escolhida pelo nome dela, como no '
      'Painel', (tester) async {
    await _open(tester, GalleryDestination.coverFlow);

    await tester.ensureVisible(find.text('A pagar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A pagar'));
    await tester.pumpAndSettle();

    expect(find.text('Página 2 de 4 · Falta pagar'), findsOneWidget);
  });

  testWidgets('a entrada roda de novo, e assenta', (tester) async {
    await _open(tester, GalleryDestination.cinematic);

    await _tapVisible(tester, find.text('Rodar de novo'));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a carteira abre o maço de novo', (tester) async {
    await _open(tester, GalleryDestination.wallet);

    await _tapVisible(tester, find.text('Abrir o maço de novo'));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpAndSettle();
    expect(find.byType(CajuiCreditCard3D), findsNWidgets(3));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a câmera avança para a tela nova, dentro do celular, e recua '
      'ao voltar', (tester) async {
    await _open(tester, GalleryDestination.camera);

    await _tapVisible(tester, find.text('Abrir o Meu mês'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('OUTUBRO DE 2026'), findsOneWidget);
    // A gallery em volta não saiu do lugar: a troca foi só no palco.
    expect(find.text('Trocar de aba'), findsOneWidget);

    await _tapVisible(tester, find.bySemanticsLabel('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('OUTUBRO DE 2026'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('as abas orbitam e cada uma guarda o seu contador', (
    tester,
  ) async {
    await _open(tester, GalleryDestination.camera);
    final more = find.text('Contar mais um');
    Finder tab(String label) => find.descendant(
      of: find.byType(CajuiNavBar),
      matching: find.text(label),
    );

    await _tapVisible(tester, more);
    await tester.pump();
    await tester.tap(more);
    await tester.pump();
    expect(find.text('2 toques nesta aba'), findsOneWidget);

    await tester.tap(tab('Painel'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('0 toques nesta aba'), findsOneWidget);
    expect(find.text('2 toques nesta aba'), findsNothing);

    await tester.tap(tab('Conversar'));
    await tester.pumpAndSettle();
    expect(find.text('2 toques nesta aba'), findsOneWidget);
  });

  testWidgets('RNF-A11Y-07 trocar para o reduzido no meio não quebra nada', (
    tester,
  ) async {
    await _open(tester, GalleryDestination.depthScroll);
    final stage = find.byType(CajuiDepthScroll);
    await reveal(tester, stage);
    await tester.pumpAndSettle();
    await tester.dragFrom(tester.getCenter(stage), const Offset(0, -300));
    await tester.pumpAndSettle();
    final scrolled = _depthOffset(tester);

    await _tapVisible(tester, find.text('Reduzido'));
    await tester.pumpAndSettle();

    // O nível caiu, e a tela não foi remontada: a rolagem ficou onde estava.
    expect(tester.takeException(), isNull);
    expect(scrolled, greaterThan(0));
    expect(_depthOffset(tester), scrolled);
  });
}

double _depthOffset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(CajuiDepthScroll),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position
    .pixels;
