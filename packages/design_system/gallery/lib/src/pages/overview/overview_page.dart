import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/overview/overview_figures.dart';
import 'package:gallery/src/pages/overview/overview_highlights.dart';
import 'package:gallery/src/pages/screens/home/home_page.dart';
import 'package:gallery/src/pages/screens/shared/phone_frame.dart';
import 'package:gallery/src/shell/gallery_author.dart';
import 'package:gallery/src/shell/gallery_destination.dart';
import 'package:gallery/src/shell/gallery_page.dart';
import 'package:gallery/src/shell/gallery_pager.dart';
import 'package:gallery/src/shell/gallery_section.dart';

/// A porta de entrada: o que é o Cajui, uma peça viva, por onde começar e
/// os números.
///
/// Antes a gallery abria em Cores, uma grade de amostras com código hex, e
/// o que o projeto tem de especial ficava do 12º item do menu em diante.
/// Quem chega frio tem um minuto: esta página precisa responder nele.
class OverviewPage extends StatelessWidget {
  /// Cria a porta de entrada.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const GalleryPage(
      title: 'Cajui · design system',
      lead:
          'O Cajui é um app Android de finanças pessoais, feito do zero. Esta '
          'gallery é o design system dele funcionando: os componentes, as '
          'telas do app em cada estado, o movimento e o som — com números '
          'inventados.',
      sections: [
        _Showcase(),
        GallerySection(
          title: 'Comece por aqui',
          description: 'O que este projeto tem de diferente, em seis páginas.',
          child: OverviewHighlights(),
        ),
        GallerySection(
          title: 'Em números',
          description: 'Contados do próprio código: mudam sozinhos.',
          child: OverviewFigures(),
        ),
        GallerySection(title: 'Como usar', child: _HowTo()),
        GallerySection(title: 'Quem fez', child: GalleryAuthor()),
      ],
    );
  }
}

class _HowTo extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'Tema, som, movimento e a cor da falta ficam em Ajustes. Cada página '
      'termina com a próxima, e o endereço muda junto: dá para mandar o link '
      'de qualquer página.',
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }
}

/// O app como ele é hoje: o Painel, a tela que abre primeiro, dentro do
/// celular e com os números inventados. Antes a página abria no widget da
/// tela inicial, uma peça de canto, e quem chegava não via o app.
class _Showcase extends StatelessWidget {
  const new();

  static const double _captionWidth = 360;

  @override
  Widget build(BuildContext context) {
    final painel = HomePage.variants().first;
    final phone = PhoneFrame(
      height: 720,
      child: Builder(builder: painel.builder),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.block),
      child: Wrap(
        spacing: CajuiSpacing.xxl,
        runSpacing: CajuiSpacing.lg,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // No celular estreito, o aparelho encolhe em vez de vazar.
          LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              width: constraints.maxWidth < PhoneFrame.width
                  ? constraints.maxWidth
                  : PhoneFrame.width,
              child: FittedBox(fit: BoxFit.scaleDown, child: phone),
            ),
          ),
          _caption(context),
        ],
      ),
    );
  }

  Widget _caption(BuildContext context) {
    final theme = CajuiTheme.of(context);
    final pager = GalleryPager.maybeOf(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _captionWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CajuiSpacing.lg,
        children: [
          Text(
            'O Painel do app: a sobra do mês, a renda e os gastos num '
            'carrossel com o nome de cada número, e as portas para o resto '
            'do app. Ao lado dele fica a conversa com a Juju, a aba que abre '
            'primeiro.',
            style: theme.typography.body.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
          CajuiButton(
            label: 'Ver todas as telas em todos os estados',
            variant: CajuiButtonVariant.secondary,
            onPressed: pager == null
                ? null
                : () => pager.onOpen(GalleryDestination.screenStates),
          ),
        ],
      ),
    );
  }
}
