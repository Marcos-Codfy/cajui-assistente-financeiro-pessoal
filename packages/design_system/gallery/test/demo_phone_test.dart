import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gallery/src/pages/overview/demo_phone.dart';
import 'package:gallery/src/pages/overview/demo_screens.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

import 'support/gallery_harness.dart';

/// [finder] só dentro do celular da Visão geral.
Finder _inPhone(Finder finder) => find.descendant(
  of: find.byType(DemoPhone),
  matching: finder,
  skipOffstage: false,
);

/// O título da tela aberta no celular: o primeiro texto grande do alto.
bool _showing(String title) =>
    _inPhone(find.text(title, skipOffstage: false)).evaluate().isNotEmpty;

/// Se o primeiro de [all] está montado e um toque no meio dele chega nele, e
/// não no rodapé preso por cima ou fora do aparelho.
/// rodapé preso por cima ou fora do aparelho.
bool _reachable(WidgetTester tester, Finder all) {
  if (all.evaluate().isEmpty) return false;
  final target = all.first;
  final hit = tester.hitTestOnBinding(tester.getCenter(target));
  final box = tester.renderObject(target);
  return hit.path.any((entry) => entry.target == box);
}

/// Rola só a tela de dentro do aparelho até o texto [text] poder ser
/// tocado, e toca. Rolar a página inteira tiraria o aparelho da janela; e a
/// lista só monta o que está perto da vista.
Future<void> _tap(WidgetTester tester, String text) async {
  final all = _inPhone(find.text(text));
  final target = all.first;
  for (var i = 0; i < 12 && !_reachable(tester, all); i++) {
    final below =
        all.evaluate().isEmpty ||
        tester.getCenter(target).dy > tester.getCenter(_phone).dy;
    await tester.drag(phoneScroll(), Offset(0, below ? -150 : 150));
    await settle(tester);
  }
  // A rolagem desliza mais um pouco depois de solta; tocar durante o
  // deslize só a pararia. E a tela nova entra com animação.
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(target);
  await settle(tester);
  await tester.pump(const Duration(seconds: 1));
}

final Finder _phone = find.byType(DemoPhone);

Future<void> _back(WidgetTester tester) async {
  await tester.tap(_inPhone(find.bySemanticsLabel('Voltar')).first);
  await settle(tester);
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  test('toda tela do celular existe na vitrine de estados', () {
    for (final route in DemoRoute.values) {
      expect(() => DemoScreens.of(route), returnsNormally, reason: '$route');
    }
  });

  testWidgets('fora do celular, o toque não navega nem quebra', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox();
        },
      ),
    );
    expect(() => DemoNav.to(context, DemoRoute.month)(), returnsNormally);
    expect(() => DemoNav.pop(context)(), returnsNormally);
  });

  testWidgets('a porta do Painel abre a tela e a seta volta', (tester) async {
    await openGallery(tester);
    expect(_showing('Outubro'), isTrue);

    await _tap(tester, 'Lançamentos');
    expect(_showing('setembro de 2026'), isTrue);
    expect(_showing('Outubro'), isFalse);

    await _back(tester);
    expect(_showing('Outubro'), isTrue);
  });

  testWidgets('caminho longo: Lançamentos, detalhe, estorno e volta', (
    tester,
  ) async {
    await openGallery(tester);
    await _tap(tester, 'Lançamentos');
    await _tap(tester, 'Padaria Pão Quente');
    expect(_showing('Lançamento'), isTrue);

    await _tap(tester, 'Registrar estorno');
    expect(_inPhone(find.text('Quanto voltou')), findsOneWidget);

    await _back(tester);
    await _back(tester);
    await _back(tester);
    expect(_showing('Outubro'), isTrue);
  });

  testWidgets('a barra do pé troca entre Conversar e Painel', (tester) async {
    await openGallery(tester);
    await _tap(tester, 'Conversar');
    expect(_showing('Juju'), isTrue);
    expect(_showing('Outubro'), isFalse);

    await _tap(tester, 'Painel');
    expect(_showing('Outubro'), isTrue);
    // A aba é a base da pilha: não há para onde voltar.
    expect(_inPhone(find.bySemanticsLabel('Voltar')), findsNothing);
  });

  testWidgets('Ajustes leva à chave de acesso, e "Gastei" abre o formulário', (
    tester,
  ) async {
    await openGallery(tester);
    await _tap(tester, 'Ajustes');
    await _tap(tester, 'Chave de acesso');
    expect(_inPhone(find.text('Copiar')), findsOneWidget);
    await _back(tester);
    await _back(tester);

    await _tap(tester, 'Gastei');
    expect(_showing('Outubro'), isFalse);
  });
}
