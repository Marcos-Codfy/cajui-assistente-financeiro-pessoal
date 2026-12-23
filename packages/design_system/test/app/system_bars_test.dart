import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A hora e os ícones do Android ficavam brancos sobre o fundo creme.
void main() {
  for (final (name, theme, icons) in [
    ('claro', CajuiThemeData.light(), Brightness.dark),
    ('escuro', CajuiThemeData.dark(), Brightness.light),
  ]) {
    testWidgets('no tema $name, os ícones do sistema contrastam com o fundo', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: CajuiAppSurface(
            theme: theme,
            feedback: const SilentFeedback(),
            child: const SizedBox.expand(),
          ),
        ),
      );

      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      expect(region.value.statusBarIconBrightness, icons);
    });
  }

  testWidgets('a tela que é sempre escura tem os ícones claros dela', (
    tester,
  ) async {
    await tester.pumpWidget(
      CajuiTheme(
        data: CajuiThemeData.light(),
        child: CajuiSystemBars(
          child: CajuiTheme(
            data: CajuiThemeData.dark(),
            child: const CajuiSystemBars(child: SizedBox.expand()),
          ),
        ),
      ),
    );

    final regions = tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
    );
    expect(
      [for (final region in regions) region.value.statusBarIconBrightness],
      [Brightness.dark, Brightness.light],
    );
  });
}
