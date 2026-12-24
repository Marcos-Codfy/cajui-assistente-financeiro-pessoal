import 'dart:math' as math;

import 'package:design_system/src/components/bill/cajui_bill_status.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_curves.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/semantic/cajui_colors.dart';
import 'package:flutter/widgets.dart';

/// O selo da conta: um círculo vazio que, ao pagar, enche, dá um pulo e tem o
/// "certo" riscado da esquerda para a direita.
///
/// Só anima na passagem para paga. A lista que já abre com contas pagas as
/// mostra prontas: dez selos pulando juntos não contariam nada.
class BillSeal extends StatefulWidget {
  /// Cria o selo de [status].
  const new({required this.status, super.key});

  /// Em aberto, vencida ou paga.
  final CajuiBillStatus status;

  @override
  State<BillSeal> createState() => _BillSealState();
}

class _BillSealState extends State<BillSeal>
    with SingleTickerProviderStateMixin {
  static const double _size = 28;
  static const double _outline = 2;

  /// Quanto o selo cresce no meio do pulo.
  static const double _hop = 0.16;

  late final AnimationController _stamp = AnimationController(
    vsync: this,
    duration: CajuiDurations.slow,
    value: _paid ? 1 : 0,
  );

  bool get _paid => widget.status == CajuiBillStatus.paid;

  @override
  void didUpdateWidget(BillSeal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasPaid = oldWidget.status == CajuiBillStatus.paid;
    if (wasPaid == _paid) return;
    final still = motionOf(context) == MotionLevel.reduced;
    if (_paid && !still) {
      _stamp.forward(from: 0);
    } else {
      _stamp.value = _paid ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _stamp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _stamp,
    builder: (context, child) => Transform.scale(
      scale: 1 + _hop * math.sin(_stamp.value * math.pi),
      child: _circle(context),
    ),
  );

  Widget _circle(BuildContext context) {
    final colors = CajuiTheme.of(context).colors;
    final still = motionOf(context) == MotionLevel.reduced;
    return AnimatedContainer(
      duration: still ? Duration.zero : CajuiDurations.fast,
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: _paid ? colors.intent.positive : colors.surface.sunken,
        shape: BoxShape.circle,
        border: Border.all(color: _ring(colors), width: _outline),
      ),
      child: _paid ? Center(child: _check(colors)) : null,
    );
  }

  Color _ring(CajuiColors colors) => switch (widget.status) {
    CajuiBillStatus.paid => colors.intent.positive,
    CajuiBillStatus.late => colors.shortfall,
    CajuiBillStatus.open => colors.text.faint,
  };

  /// O "certo" descoberto aos poucos: começa depois de o círculo encher.
  Widget _check(CajuiColors colors) => ClipRect(
    clipper: _Reveal(
      const Interval(0.3, 1, curve: CajuiCurves.enter).transform(_stamp.value),
    ),
    child: CajuiIcon(CajuiIconData.check, size: 16, color: colors.surface.base),
  );
}

/// Mostra só a parte esquerda, na proporção pedida.
class _Reveal extends CustomClipper<Rect> {
  const new(this.share);

  final double share;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * share, size.height);

  @override
  bool shouldReclip(_Reveal old) => old.share != share;
}
