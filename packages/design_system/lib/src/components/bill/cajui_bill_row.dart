import 'package:design_system/src/components/amount/cajui_amount_text.dart';
import 'package:design_system/src/components/bill/cajui_bill_status.dart';
import 'package:design_system/src/components/button/cajui_button.dart';
import 'package:design_system/src/components/button/cajui_button_size.dart';
import 'package:design_system/src/components/button/cajui_button_variant.dart';
import 'package:design_system/src/icons/cajui_icon.dart';
import 'package:design_system/src/icons/cajui_icon_data.dart';
import 'package:design_system/src/motion/motion_level.dart';
import 'package:design_system/src/motion/motion_of.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:design_system/src/tokens/semantic/cajui_colors.dart';
import 'package:flutter/widgets.dart';

/// Uma conta a pagar, com o botão que diz "paguei" (23/12/2026).
///
/// O selo à esquerda enche e ganha o "certo" quando a conta é paga. O
/// subtítulo diz o mesmo em palavras, para quem não vê a cor (RN-862).
class CajuiBillRow extends StatelessWidget {
  /// Cria a linha.
  const new({
    required this.title,
    required this.subtitle,
    required this.cents,
    required this.status,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// O nome da conta: "Aluguel".
  final String title;

  /// Quando vence e como está: "vence dia 10".
  final String subtitle;

  /// O valor, em centavos.
  final int cents;

  /// Em aberto, vencida ou paga.
  final CajuiBillStatus status;

  /// O texto do botão: "Paguei", "Desfazer". Nulo esconde o botão.
  final String? actionLabel;

  /// Chamado ao tocar no botão.
  final VoidCallback? onAction;

  static const double _seal = 28;
  static const double _outline = 2;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: CajuiSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colors.surface.sunken,
          borderRadius: const BorderRadius.all(CajuiRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(CajuiSpacing.md),
          child: Row(
            spacing: CajuiSpacing.md,
            children: [
              _mark(context, theme.colors),
              Expanded(child: _texts(context)),
              ?_action(),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _action() {
    final label = actionLabel;
    if (label == null) return null;
    // O leitor de tela ouvia "Paguei" seis vezes, sem saber de qual conta.
    return Semantics(
      hint: title,
      child: CajuiButton(
        label: label,
        size: CajuiButtonSize.compact,
        variant: status == CajuiBillStatus.paid
            ? CajuiButtonVariant.ghost
            : CajuiButtonVariant.secondary,
        onPressed: onAction,
      ),
    );
  }

  /// O valor fica embaixo do nome, e não ao lado do botão: com a letra
  /// ampliada os dois não cabiam na mesma linha.
  Widget _texts(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.typography.body.copyWith(
            color: theme.colors.text.primary,
          ),
        ),
        CajuiAmountText(cents),
        Text(
          subtitle,
          style: theme.typography.caption.copyWith(
            color: theme.colors.text.muted,
          ),
        ),
      ],
    );
  }

  Widget _mark(BuildContext context, CajuiColors colors) {
    final paid = status == CajuiBillStatus.paid;
    final ring = switch (status) {
      CajuiBillStatus.paid => colors.intent.positive,
      CajuiBillStatus.late => colors.shortfall,
      CajuiBillStatus.open => colors.text.faint,
    };
    return AnimatedContainer(
      duration: motionOf(context) == MotionLevel.reduced
          ? Duration.zero
          : CajuiDurations.base,
      width: _seal,
      height: _seal,
      decoration: BoxDecoration(
        color: paid ? colors.intent.positive : colors.surface.sunken,
        shape: BoxShape.circle,
        border: Border.all(color: ring, width: _outline),
      ),
      child: paid
          ? Center(
              child: CajuiIcon(
                CajuiIconData.check,
                size: 16,
                color: colors.surface.base,
              ),
            )
          : null,
    );
  }
}
