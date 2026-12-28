import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_chip.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// O alto da conversa por voz: com quem se fala, o modelo em uso e a saída.
class VoiceTalkHeader extends StatelessWidget {
  /// Cria o alto da tela.
  const new({required this.onModel, required this.onLeave, super.key});

  /// Abre a escolha do modelo.
  final VoidCallback onModel;

  /// Encerra a conversa.
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Row(
      spacing: CajuiSpacing.sm,
      children: [
        // Com a letra grande, a pílula desce em vez de espremer o título.
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: CajuiSpacing.sm,
            children: [
              Text(
                'Conversa com a ${AssistantIdentity.name}',
                style: theme.typography.label.copyWith(
                  color: theme.colors.text.muted,
                ),
              ),
              JujuModeChip(JujuChannel.voice, onPressed: onModel),
            ],
          ),
        ),
        CajuiIconButton(
          icon: CajuiIconData.close,
          semanticLabel: 'Sair da conversa por voz',
          onPressed: onLeave,
        ),
      ],
    );
  }
}
