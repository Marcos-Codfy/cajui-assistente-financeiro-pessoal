import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';

/// O esqueleto comum das telas de estado: o mesmo `CajuiScreen` do app, com
/// a seta de voltar quando a tela é aberta a partir de outra.
///
/// Antes este arquivo redesenhava o alto da tela por conta própria e ficou
/// sem a seta que o app mostra; usar o componente do app evita que os dois
/// se afastem de novo.
class MockScreen extends StatelessWidget {
  /// Cria a tela [title] com o conteúdo [children].
  const new({
    required this.title,
    required this.children,
    this.overline,
    this.footer,
    this.back = false,
    super.key,
  });

  /// O título da tela.
  final String title;

  /// A linha miúda acima do título: o mês, o passo.
  final String? overline;

  /// O conteúdo, de cima para baixo.
  final List<Widget> children;

  /// As ações principais, presas ao pé da tela.
  final Widget? footer;

  /// Se a tela mostra a seta de voltar, como as telas que o app empilha.
  final bool back;

  @override
  Widget build(BuildContext context) {
    return CajuiScreen(
      title: title,
      overline: overline,
      footer: footer,
      onBack: back ? DemoNav.pop(context) : null,
      children: children,
    );
  }
}
