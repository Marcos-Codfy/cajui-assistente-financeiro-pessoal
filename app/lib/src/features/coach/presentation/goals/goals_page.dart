import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/budget_coordinator.dart';
import 'package:cajui/src/features/coach/presentation/coach_coordinator.dart';
import 'package:cajui/src/features/coach/presentation/goals/goal_card.dart';
import 'package:cajui/src/features/coach/presentation/goals/goals_state.dart';
import 'package:cajui/src/features/coach/presentation/goals/goals_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// As metas de guardar dinheiro (RN-1140): quanto já há em cada uma, quanto
/// falta e quanto guardar por mês.
class GoalsPage extends ConsumerStatefulWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  /// A meta de onde se tentou tirar mais do que havia.
  GoalProgress? _overdrawn;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(goalsViewModelProvider);
    return CajuiScreen(
      title: 'Metas',
      onBack: context.back,
      footer: switch (state) {
        GoalsReady(readOnly: false, goals: [_, ...]) => _create(),
        _ => null,
      },
      children: switch (state) {
        GoalsLoading() => const [CajuiSkeleton(height: 148)],
        GoalsReady(goals: []) => [_empty(state)],
        GoalsReady() => _goals(state),
      },
    );
  }

  Widget _create() => CajuiButton(
    label: 'Criar outra meta',
    icon: CajuiIconData.plus,
    expand: true,
    onPressed: _openForm,
  );

  void _openForm([SavingsGoal? goal]) => unawaited(
    context.coordinator(coachCoordinatorProvider).openGoalForm(goal),
  );

  Widget _empty(GoalsReady state) => CajuiEmptyState(
    title: 'Nenhuma meta ainda',
    message:
        'Uma reserva, uma viagem, quitar algo à vista. Diga quanto quer '
        'juntar, e o Cajuí mostra quanto guardar por mês.',
    action: state.readOnly
        ? null
        : CajuiNoticeAction(label: 'Criar a primeira', onPressed: _openForm),
  );

  List<Widget> _goals(GoalsReady state) => [
    if (_overdrawn case final goal?) ...[
      _limit(goal),
      const SizedBox(height: CajuiSpacing.lg),
    ],
    for (final progress in state.goals) ...[
      GoalCard(
        key: ValueKey(progress.goal.id),
        progress: progress,
        month: state.month,
        onSave: state.readOnly
            ? null
            : () => unawaited(_save(progress, state.month)),
        onTakeOut: state.readOnly ? null : () => unawaited(_takeOut(progress)),
        onEdit: state.readOnly ? null : () => _openForm(progress.goal),
      ),
      const SizedBox(height: CajuiSpacing.xl),
    ],
  ];

  Widget _limit(GoalProgress progress) => CajuiNotice(
    intent: CajuiNoticeIntent.info,
    what:
        'Há ${BrlFormatter.format(progress.saved.cents)} guardados em '
        '${progress.goal.name}.',
    meaning: 'O valor pedido era maior, então nada mudou.',
    onDismiss: () => setState(() => _overdrawn = null),
  );

  Future<void> _save(GoalProgress progress, BudgetMonth month) async {
    final feedback = CajuiFeedbackScope.of(context);
    final model = ref.read(goalsViewModelProvider.notifier);
    final monthly = progress.perMonth(month);
    final cents = await _ask(
      title: 'Guardar para ${progress.goal.name}',
      label: 'Quanto guardar',
      explanation:
          'O valor sai do seu saldo e passa a contar na meta. Faça também a '
          'transferência no banco: o Cajuí só registra.',
      initialCents: monthly?.cents ?? 0,
    );
    if (cents == null || cents == 0) return;
    await model.save(progress.goal, cents);
    feedback.saved();
  }

  Future<void> _takeOut(GoalProgress progress) async {
    final feedback = CajuiFeedbackScope.of(context);
    final model = ref.read(goalsViewModelProvider.notifier);
    final cents = await _ask(
      title: 'Tirar de ${progress.goal.name}',
      label: 'Quanto tirar',
      explanation: 'O valor sai da meta e volta para o seu saldo.',
    );
    if (cents == null || cents == 0) return;
    final done = await model.takeOut(progress.goal, cents);
    if (done) feedback.saved();
    if (mounted) setState(() => _overdrawn = done ? null : progress);
  }

  Future<int?> _ask({
    required String title,
    required String label,
    required String explanation,
    int initialCents = 0,
  }) => context
      .coordinator(budgetCoordinatorProvider)
      .askAmount(
        title: title,
        label: label,
        explanation: explanation,
        initialCents: initialCents,
      );
}
