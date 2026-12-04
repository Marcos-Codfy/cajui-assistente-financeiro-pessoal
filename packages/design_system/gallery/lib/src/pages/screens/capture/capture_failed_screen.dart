import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/capture/capture_error.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// A captura que não deu, como o `ErrorNotice` do app a desenha: o texto do
/// catálogo num aviso só, com as saídas dentro dele, e o código embaixo.
///
/// O código aparece porque erro de captura é dos que se pesquisa; nos de
/// lançamento ele seria ruído.
class CaptureFailedScreen extends StatelessWidget {
  /// Cria a tela do erro [error].
  const new(this.error, {super.key});

  /// O erro do catálogo.
  final CaptureError error;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final [first, ...rest] = error.actions;
    return MockScreen(
      back: true,
      title: 'Comprovante',
      children: [
        CajuiNotice(
          what: error.message,
          primaryAction: CajuiNoticeAction(label: first, onPressed: () {}),
          secondaryAction: rest.isEmpty
              ? null
              : CajuiNoticeAction(label: rest.first, onPressed: () {}),
        ),
        Padding(
          padding: const EdgeInsets.only(top: CajuiSpacing.xs),
          child: Text(
            'Código ${error.code}',
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.faint,
            ),
          ),
        ),
      ],
    );
  }
}
