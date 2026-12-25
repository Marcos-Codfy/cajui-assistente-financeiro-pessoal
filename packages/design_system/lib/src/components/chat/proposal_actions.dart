import 'dart:async';

import 'package:design_system/src/components/button/cajui_button.dart';
import 'package:design_system/src/components/button/cajui_button_variant.dart';
import 'package:design_system/src/tokens/primitives/cajui_durations.dart';
import 'package:design_system/src/tokens/primitives/cajui_spacing.dart';
import 'package:flutter/widgets.dart';

/// Os dois botões de uma proposta: confirmar e voltar atrás.
///
/// Travam por um instante depois de um toque: um toque duplo aqui guardaria a
/// mesma compra duas vezes.
class ProposalActions extends StatefulWidget {
  /// Cria os botões.
  const new({
    required this.confirmLabel,
    required this.onConfirm,
    required this.cancelLabel,
    required this.onCancel,
    this.isDestructive = false,
    this.isBusy = false,
    this.hidesConfirm = false,
    super.key,
  });

  /// O botão que confirma: "Guardar", "Apagar".
  final String confirmLabel;

  /// Confirma. Nulo desliga o botão.
  final VoidCallback? onConfirm;

  /// O botão que volta atrás: "Corrigir".
  final String cancelLabel;

  /// Volta atrás. Nulo desliga o botão.
  final VoidCallback? onCancel;

  /// Se confirmar apaga algo.
  final bool isDestructive;

  /// Se a confirmação está a caminho.
  final bool isBusy;

  /// Se só o botão de voltar aparece, enquanto não há o que confirmar.
  final bool hidesConfirm;

  @override
  State<ProposalActions> createState() => _ProposalActionsState();
}

class _ProposalActionsState extends State<ProposalActions> {
  Timer? _lock;

  @override
  void dispose() {
    _lock?.cancel();
    super.dispose();
  }

  /// O trinco solta sozinho: se guardar falhar, a pessoa tenta de novo.
  void _once(VoidCallback action) {
    if (_lock?.isActive ?? false) return;
    _lock = Timer(CajuiDurations.slowest, () {});
    action();
  }

  VoidCallback? _guarded(VoidCallback? action) =>
      action == null ? null : () => _once(action);

  /// Lado a lado quando cabe; um embaixo do outro com a fonte grande, em vez
  /// de cortar o texto do botão.
  @override
  Widget build(BuildContext context) {
    final cancel = CajuiButton(
      label: widget.cancelLabel,
      variant: CajuiButtonVariant.secondary,
      onPressed: _guarded(widget.onCancel),
      expand: true,
    );
    if (widget.hidesConfirm) return cancel;
    final confirm = CajuiButton(
      label: widget.confirmLabel,
      variant: widget.isDestructive
          ? CajuiButtonVariant.destructive
          : CajuiButtonVariant.primary,
      onPressed: _guarded(widget.onConfirm),
      loading: widget.isBusy,
      expand: true,
    );
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(spacing: CajuiSpacing.sm, children: [confirm, cancel]);
    }
    return Row(
      spacing: CajuiSpacing.sm,
      children: [
        Expanded(child: cancel),
        Expanded(child: confirm),
      ],
    );
  }
}
