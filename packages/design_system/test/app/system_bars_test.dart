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
}
