import 'dart:math' as math;

import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O palco da conversa por voz: o orbe grande no meio, ou pequeno no alto
/// quando a resposta traz cartões, que ocupam o resto da tela (25/12/2026).
class VoiceTalkStage extends StatelessWidget {
  /// Cria o palco. Sem [cards], o orbe fica no meio.
  const new({required this.orb, required this.cards, super.key});

  /// O orbe.
  final Widget orb;

  /// Os cartões da resposta.
  final Widget? cards;

  static const double _large = 380;
  static const double _small = 112;

  @override
  Widget build(BuildContext context) {
    final animate = CajuiTheme.of(context).motionLevel.allowsSpring;
    final duration = animate ? CajuiDurations.slowest : Duration.zero;
    return LayoutBuilder(
      builder: (context, box) {
        final hasCards = cards != null;
        final room = math.min(box.maxWidth, box.maxHeight);
        final size = math.min(hasCards ? _small : _large, room);
        return Stack(
          children: [
            AnimatedPositioned(
              duration: duration,
              curve: CajuiCurves.enter,
              top: hasCards ? 0 : (box.maxHeight - size) / 2,
              left: (box.maxWidth - size) / 2,
              width: size,
              height: size,
              child: orb,
            ),
            Positioned.fill(
              top: math.min(_small + CajuiSpacing.md, box.maxHeight),
              child: _board(duration),
            ),
          ],
        );
      },
    );
  }

  /// Os cartões entram esmaecendo enquanto o orbe sobe. Sem eles, o lugar não
  /// segura toque nenhum: o orbe grande está ali.
  Widget _board(Duration duration) => IgnorePointer(
    ignoring: cards == null,
    child: AnimatedSwitcher(
      duration: duration,
      switchInCurve: CajuiCurves.enter,
      child: switch (cards) {
        null => const SizedBox.shrink(),
        final Widget board => SingleChildScrollView(
          key: board.key,
          child: board,
        ),
      },
    ),
  );
}
