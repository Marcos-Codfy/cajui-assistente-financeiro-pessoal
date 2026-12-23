import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O alto-falante, e "Falando" com os pontos que respiram enquanto a Juju
/// fala esta resposta.
class AssistantListenButton extends StatelessWidget {
  /// Cria o botão.
  const new({required this.onPressed, required this.isSpeaking, super.key});

  /// Fala a resposta, ou cala.
  final VoidCallback onPressed;

  /// Se é esta resposta que está sendo falada agora.
  final bool isSpeaking;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Row(
      children: [
        CajuiIconButton(
          icon: CajuiIconData.sound,
          semanticLabel: isSpeaking ? 'Parar de falar' : 'Ouvir a resposta',
          onPressed: onPressed,
        ),
        if (isSpeaking) ...[
          const SizedBox(width: CajuiSpacing.xs),
          CajuiLoadingDots(
            color: theme.colors.action.primary,
            semanticLabel: 'Falando',
          ),
          const SizedBox(width: CajuiSpacing.sm),
          Text(
            'Falando · toque para parar',
            style: theme.typography.caption.copyWith(
              color: theme.colors.text.muted,
            ),
          ),
        ],
      ],
    );
  }
}
