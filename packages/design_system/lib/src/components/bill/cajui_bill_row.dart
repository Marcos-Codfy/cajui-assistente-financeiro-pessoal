import 'package:design_system/src/components/amount/cajui_amount_text.dart';
import 'package:design_system/src/components/bill/bill_seal.dart';
import 'package:design_system/src/components/bill/cajui_bill_status.dart';
import 'package:design_system/src/components/button/cajui_button.dart';
import 'package:design_system/src/components/button/cajui_button_size.dart';
import 'package:design_system/src/components/button/cajui_button_variant.dart';
import 'package:design_system/src/format/brl_formatter.dart';
import 'package:design_system/src/interaction/cajui_pressable.dart';
import 'package:design_system/src/interaction/cajui_touch.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/tokens/primitives/cajui_radius.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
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
    this.onPressed,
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

  /// Abre o detalhe da conta, ao tocar no corpo da linha. O botão da direita
  /// continua sendo outro alvo: pagar nunca acontece por engano ao abrir.
  final VoidCallback? onPressed;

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
              Expanded(child: _body(context)),
              ?_action(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final body = Row(
      spacing: CajuiSpacing.md,
      children: [
        BillSeal(status: status),
        Expanded(child: _texts(context)),
      ],
    );
    final open = onPressed;
    if (open == null) return body;
    return CajuiPressable(
      onPressed: open,
      touch: CajuiTouch.card,
      fill: true,
      radius: const BorderRadius.all(CajuiRadius.sm),
      semanticLabel: '$title, ${BrlFormatter.format(cents)}, $subtitle',
      builder: (_, _) => body,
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
}
