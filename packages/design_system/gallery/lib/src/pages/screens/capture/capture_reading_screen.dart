import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/mock_screen.dart';

/// "Lendo o comprovante": os pontos e, num PDF de várias páginas, a página
/// em leitura — que vem do trabalho de verdade, e não de animação.
///
/// Não há botão: a leitura é curta, e a fila segue sozinha.
class CaptureReadingScreen extends StatelessWidget {
  /// Cria a tela lendo a página [page] de [of], com [waiting] na fila.
  const new({this.page, this.of, this.waiting = 0, super.key});

  /// A página em leitura; nula em imagem e texto.
  final int? page;

  /// O total de páginas.
  final int? of;

  /// Quantos comprovantes esperam depois deste.
  final int waiting;

  /// "e mais 2 na fila", quando a pessoa compartilhou vários de uma vez.
  String? get _waitingLabel => switch (waiting) {
    0 => null,
    1 => 'e mais 1 na fila',
    _ => 'e mais $waiting na fila',
  };

  @override
  Widget build(BuildContext context) {
    final (at, total) = (page, of);
    return MockScreen(
      back: true,
      title: 'Lendo o comprovante',
      overline: _waitingLabel,
      children: [
        const Text('Lendo o comprovante.'),
        const SizedBox(height: CajuiSpacing.xl),
        Align(
          alignment: Alignment.centerLeft,
          child: CajuiLoadingDots(
            color: CajuiTheme.of(context).colors.action.primary,
            semanticLabel: 'Lendo o comprovante',
          ),
        ),
        // A página só aparece com mais de uma: "página 1 de 1" não diz nada.
        if (at != null && total != null && total > 1) ...[
          const SizedBox(height: CajuiSpacing.md),
          Text('página $at de $total'),
        ],
      ],
    );
  }
}
