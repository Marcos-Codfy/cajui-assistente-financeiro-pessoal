import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

/// O anel pequeno das listas: quanto do parcelamento já foi.
class DebtRing extends StatelessWidget {
  /// Cria o anel de [done] em [total].
  const new({required this.done, required this.total, super.key});

  /// Quantas parcelas já foram pagas.
  final int done;

  /// Quantas são ao todo.
  final int total;

  @override
  Widget build(BuildContext context) => CajuiProgressRing(
    done: done,
    total: total,
    size: CajuiSpacing.section,
    center: const SizedBox.shrink(),
  );
}
