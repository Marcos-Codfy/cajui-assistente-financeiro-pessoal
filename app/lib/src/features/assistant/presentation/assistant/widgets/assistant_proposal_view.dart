import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O cadastro que a Juju entendeu, à espera do sim (RN-1170). O mesmo cartão
/// serve à conversa escrita e à conversa por voz.
class AssistantProposalView extends StatelessWidget {
  /// Cria o cartão.
  const new(this.proposal, {required this.onAnswer, super.key});

  /// O que será gravado.
  final AssistantProposal proposal;

  /// Chamado com "Sim" ou "Não"; nulo quando a conversa já seguiu.
  final ValueChanged<String>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final answer = onAnswer;
    return CajuiProposalCard(
      title: proposal.title,
      rows: proposal.lines,
      confirmLabel: switch (proposal.action) {
        'apagar' => 'Apagar',
        'corrigir' => 'Corrigir',
        _ => 'Guardar',
      },
      onConfirm: answer == null ? null : () => answer('Sim'),
      cancelLabel: 'Agora não',
      onCancel: answer == null ? null : () => answer('Não'),
      isDestructive: proposal.isRemoval,
    );
  }
}
