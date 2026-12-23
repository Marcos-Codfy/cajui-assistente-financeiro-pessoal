import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Põe a hora e os ícones do sistema na cor que se lê sobre o tema em vigor.
///
/// Sem isto eles ficavam brancos sobre o creme, quase invisíveis (S22,
/// 23/12/2026). A tela que troca o tema só para ela, como a conversa por
/// voz, usa de novo: vale a marcação mais próxima do topo da tela.
class CajuiSystemBars extends StatelessWidget {
  /// Ajusta as barras do sistema em torno de [child].
  const new({required this.child, super.key});

  /// O que fica debaixo das barras.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = CajuiTheme.of(context).colors.brightness == Brightness.dark;
    return AnnotatedRegion(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: child,
    );
  }
}
