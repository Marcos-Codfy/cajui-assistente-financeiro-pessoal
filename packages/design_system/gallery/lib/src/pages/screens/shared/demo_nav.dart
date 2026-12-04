import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/shared/demo_route.dart';

/// O caminho de um toque numa réplica até a navegação do celular da Visão
/// geral.
///
/// As réplicas são as mesmas em toda a gallery. Fora do celular da Visão
/// geral não há [DemoNav] acima delas, e o toque não faz nada, como antes;
/// dentro dele, o toque abre a tela de verdade. Assim a tela não precisa
/// saber onde está sendo mostrada.
class DemoNav extends InheritedWidget {
  /// Cria a navegação: [open] empilha uma tela e [back] volta uma.
  const new({
    required this.open,
    required this.back,
    required super.child,
    super.key,
  });

  /// Abre [DemoRoute] por cima da tela atual (ou troca de aba).
  final ValueChanged<DemoRoute> open;

  /// Volta para a tela de baixo.
  final VoidCallback back;

  /// O toque que abre [route]. A busca pela navegação fica para a hora do
  /// toque, então o mesmo botão serve dentro e fora do celular.
  static VoidCallback to(BuildContext context, DemoRoute route) =>
      () => context.getInheritedWidgetOfExactType<DemoNav>()?.open(route);

  /// O toque que volta uma tela: a seta do alto e os botões que fecham um
  /// formulário, como "Salvar".
  static VoidCallback pop(BuildContext context) =>
      () => context.getInheritedWidgetOfExactType<DemoNav>()?.back();

  @override
  bool updateShouldNotify(DemoNav oldWidget) => false;
}
