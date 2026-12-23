import 'package:cajui/src/features/coach/application/coach_words.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Uma meta: quanto já há, quanto falta e o que dá para fazer com ela.
class GoalCard extends StatelessWidget {
  /// Cria o cartão de [progress], visto em [month]. Sem as ações, é a
  /// consulta pela web.
  const new({
    required this.progress,
    required this.month,
    this.onSave,
    this.onTakeOut,
    this.onEdit,
    super.key,
  });

  /// A meta e o andamento.
  final GoalProgress progress;

  /// O mês de hoje.
  final BudgetMonth month;

  /// Guardar mais.
  final VoidCallback? onSave;

  /// Tirar de volta para o saldo.
  final VoidCallback? onTakeOut;

  /// Mudar ou encerrar a meta.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CajuiStatCard(
        label: progress.goal.name,
        cents: progress.saved.cents,
        tone: progress.isReached
            ? CajuiAmountTone.positive
            : CajuiAmountTone.neutral,
        caption: CoachWords.goalCaption(progress, month),
        meter: progress.percent / 100,
        glowing: progress.isReached,
      ),
      if (onSave != null) ...[
        const SizedBox(height: CajuiSpacing.sm),
        _actions(),
      ],
    ],
  );

  Widget _actions() => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      _button('Guardar', onSave, CajuiButtonVariant.primary),
      if (progress.saved.isPositive)
        _button('Tirar', onTakeOut, CajuiButtonVariant.secondary),
      _button('Editar', onEdit, CajuiButtonVariant.ghost),
    ],
  );

  static Widget _button(
    String label,
    VoidCallback? onPressed,
    CajuiButtonVariant variant,
  ) => CajuiButton(
    label: label,
    size: CajuiButtonSize.compact,
    variant: variant,
    onPressed: onPressed,
  );
}
