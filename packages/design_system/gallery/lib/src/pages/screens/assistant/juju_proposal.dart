import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:gallery/src/pages/screens/assistant/juju_answer.dart';

/// O "Entendi assim" dentro da conversa: nada é gravado até o toque. Depois
/// dele, o cartão fica como registro, sem botão ativo, e a resposta diz o que
/// foi feito.
class JujuProposal extends StatefulWidget {
  /// Cria a proposta de incluir ou de apagar.
  const new({
    required this.title,
    required this.rows,
    required this.confirmLabel,
    required this.saved,
    this.isDestructive = false,
    super.key,
  });

  /// A frase de cima do cartão.
  final String title;

  /// O que ela entendeu.
  final List<({String label, String value})> rows;

  /// O botão que confirma.
  final String confirmLabel;

  /// O que ela responde depois, e o que fica ao lado do "Desfazer".
  final ({String answer, String done}) saved;

  /// Se confirmar apaga algo.
  final bool isDestructive;

  @override
  State<JujuProposal> createState() => _JujuProposalState();
}

class _JujuProposalState extends State<JujuProposal> {
  /// Nulo enquanto ninguém respondeu.
  bool? _confirmed;

  bool get _waiting => _confirmed == null;

  void _answer({required bool confirmed}) {
    if (confirmed) CajuiFeedbackScope.of(context).saved();
    setState(() => _confirmed = confirmed);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: CajuiSpacing.md,
    children: [
      CajuiProposalCard(
        title: widget.title,
        rows: widget.rows,
        confirmLabel: widget.confirmLabel,
        onConfirm: _waiting ? () => _answer(confirmed: true) : null,
        cancelLabel: 'Corrigir',
        onCancel: _waiting ? () => _answer(confirmed: false) : null,
        isDestructive: widget.isDestructive,
      ),
      if (_confirmed case final confirmed?) _reply(confirmed: confirmed),
    ],
  );

  Widget _reply({required bool confirmed}) => confirmed
      ? JujuAnswer(widget.saved.answer, done: widget.saved.done)
      : const JujuAnswer('Não guardei nada. O que eu mudo?');
}
