import 'package:design_system/src/components/card/cajui_card.dart';
import 'package:design_system/src/components/chat/proposal_actions.dart';
import 'package:design_system/src/theme/cajui_theme.dart';
import 'package:design_system/src/theme/cajui_theme_data.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// O "Entendi assim" da conversa: o que o assistente entendeu, linha por
/// linha, antes de guardar. Nada muda até a pessoa confirmar.
///
/// Os dois botões travam por um instante depois de um toque. Um toque duplo
/// aqui guardaria a mesma compra duas vezes. Depois da resposta, passe os dois
/// callbacks nulos: o cartão fica na conversa como registro, sem ação.
class CajuiProposalCard extends StatelessWidget {
  /// Cria a proposta [title], com os dados de [rows].
  const new({
    required this.title,
    required this.rows,
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.isDestructive = false,
    super.key,
  });

  /// A frase de cima: "Entendi assim", "Vou apagar esta compra".
  final String title;

  /// O que foi entendido, na ordem em que se lê: "Cartão", "Nubank".
  final List<({String label, String value})> rows;

  /// O botão que confirma: "Guardar", "Apagar".
  final String confirmLabel;

  /// Confirma. Nulo desliga o botão.
  final VoidCallback? onConfirm;

  /// O botão que volta atrás: "Corrigir".
  final String cancelLabel;

  /// Volta atrás. Nulo desliga o botão.
  final VoidCallback? onCancel;

  /// Se confirmar apaga algo: o botão muda de cor, e o texto dele diz o quê.
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return CajuiCard(
      padding: const EdgeInsets.all(CajuiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(title, style: theme.typography.bodyStrong),
          ),
          const SizedBox(height: CajuiSpacing.sm),
          for (final row in rows) _row(theme, row),
          const SizedBox(height: CajuiSpacing.md),
          _actions(),
        ],
      ),
    );
  }

  /// Nome e valor viram uma frase só para o leitor de tela. Os dois quebram
  /// linha: um nome de compra comprido aparece inteiro, porque é isso que a
  /// pessoa veio conferir.
  Widget _row(CajuiThemeData theme, ({String label, String value}) row) {
    final muted = theme.typography.body.copyWith(
      color: theme.colors.text.muted,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: CajuiSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CajuiSpacing.md,
          children: [
            Expanded(flex: 2, child: Text(row.label, style: muted)),
            Expanded(
              flex: 3,
              child: Text(
                row.value,
                textAlign: TextAlign.end,
                style: theme.typography.bodyStrong,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions() => ProposalActions(
    confirmLabel: confirmLabel,
    onConfirm: onConfirm,
    cancelLabel: cancelLabel,
    onCancel: onCancel,
    isDestructive: isDestructive,
  );
}
