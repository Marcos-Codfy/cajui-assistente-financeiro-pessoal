import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/overview/demo_screens.dart';
import 'package:gallery/src/pages/screens/shared/demo_nav.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';
import 'package:gallery/src/pages/screens/shared/phone_frame.dart';

/// O celular da Visão geral, que navega como o app: tocar numa porta abre a
/// tela, a seta volta, e a barra do pé troca entre Conversar e Painel.
///
/// Só a foto e a galeria ficam paradas, porque abrem a câmera e os arquivos
/// do aparelho, que a web não tem.
class DemoPhone extends StatefulWidget {
  /// Cria o celular aberto no Painel, com [height] de altura.
  const new({this.height = 720, super.key});

  /// A altura do aparelho.
  final double height;

  @override
  State<DemoPhone> createState() => _DemoPhoneState();
}

class _DemoPhoneState extends State<DemoPhone> {
  /// As telas abertas, a de cima por último. Nunca fica vazia: a de baixo é
  /// sempre uma das abas.
  final List<DemoRoute> _stack = [DemoRoute.panel];

  void _open(DemoRoute route) => setState(() {
    if (DemoScreens.isTab(route)) _stack.clear();
    if (_stack.isEmpty || _stack.last != route) _stack.add(route);
  });

  void _back() => setState(() {
    if (_stack.length > 1) _stack.removeLast();
  });

  @override
  Widget build(BuildContext context) {
    final screen = DemoScreens.of(_stack.last);
    return DemoNav(
      open: _open,
      back: _back,
      child: PhoneFrame(
        height: widget.height,
        // A chave muda a cada tela: a de baixo não empresta o estado (a
        // rolagem, o chip marcado) para a que abre por cima.
        child: KeyedSubtree(
          key: ValueKey((_stack.length, _stack.last)),
          child: Builder(builder: screen.builder),
        ),
      ),
    );
  }
}
