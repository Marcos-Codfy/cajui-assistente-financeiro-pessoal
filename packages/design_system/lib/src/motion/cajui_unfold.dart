import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:flutter/widgets.dart';

/// Um lugar que abre, fecha e troca de conteúdo sem pulo: a altura desliza e
/// o conteúdo novo aparece por cima do antigo.
///
/// É o que faz a ficha da conversa parecer um cartão que se completa, e não
/// uma pilha de cartões que se trocam. Dê uma `Key` a cada conteúdo: é ela
/// que diz que ele mudou.
class CajuiUnfold extends StatelessWidget {
  /// Mostra [child]; nulo fecha.
  const new({required this.child, super.key});

  /// O conteúdo de agora.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final content = child ?? const SizedBox(width: double.infinity);
    if (!CajuiTheme.of(context).motionLevel.allowsSpring) return content;
    return AnimatedSize(
      duration: CajuiDurations.base,
      curve: CajuiCurves.enter,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: CajuiDurations.base,
        switchInCurve: CajuiCurves.enter,
        switchOutCurve: CajuiCurves.exit,
        layoutBuilder: _onlyCurrentTakesSpace,
        child: content,
      ),
    );
  }

  /// Quem está saindo não segura a altura: senão a gaveta só começaria a
  /// fechar depois de o conteúdo sumir.
  static Widget _onlyCurrentTakesSpace(Widget? current, List<Widget> leaving) =>
      Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final old in leaving)
            Positioned(top: 0, left: 0, right: 0, child: old),
          ?current,
        ],
      );
}
