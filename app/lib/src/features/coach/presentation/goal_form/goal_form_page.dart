import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/presentation/goal_form/goal_form_state.dart';
import 'package:cajui/src/features/coach/presentation/goal_form/goal_form_view_model.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Criar uma meta, ou mudar e encerrar a que existe (RN-1140).
class GoalFormPage extends ConsumerStatefulWidget {
  /// Cria a tela. [goal] nula é meta nova.
  const new({this.goal, super.key});

  /// A meta a mudar.
  final SavingsGoal? goal;

  @override
  ConsumerState<GoalFormPage> createState() => _GoalFormPageState();
}

class _GoalFormPageState extends ConsumerState<GoalFormPage> {
  late final _name = TextEditingController(text: widget.goal?.name);

  static const _gap = SizedBox(height: CajuiSpacing.lg);
  static const _noDeadline = 'Sem prazo';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _closeWhenSaved(GoalFormState? before, GoalFormState now) {
    if (now is! GoalFormSaved || before is GoalFormSaved) return;
    CajuiFeedbackScope.of(context).saved();
    context.back();
  }

  @override
  Widget build(BuildContext context) {
    final provider = goalFormViewModelProvider(widget.goal);
    ref.listen(provider, _closeWhenSaved);
    final state = ref.watch(provider);
    final model = ref.read(provider.notifier);
    return CajuiScreen(
      title: widget.goal == null ? 'Nova meta' : 'Mudar a meta',
      onBack: context.back,
      footer: _footer(state, model),
      children: [
        ..._fields(state, model),
        if (widget.goal != null) ...[_gap, _close(model)],
      ],
    );
  }

  List<Widget> _fields(GoalFormState state, GoalFormViewModel model) => [
    CajuiTextField(
      label: 'Para quê',
      controller: _name,
      hint: 'Reserva de emergência',
      maxLength: SavingsGoal.maxName,
      onChanged: model.rename,
    ),
    _gap,
    CajuiAmountField(
      label: 'Quanto quer juntar',
      initialCents: state.draft.cents,
      onChanged: model.changeTarget,
    ),
    _gap,
    CajuiSelectField(
      label: 'Até quando',
      value: _labelOf(state.draft.byMonth),
      helper: 'Com prazo, o Cajuí diz quanto guardar por mês.',
      onPressed: () => unawaited(_pickMonth(state, model)),
    ),
  ];

  static String _labelOf(BudgetMonth? month) =>
      month == null ? _noDeadline : DateLabels.month(month);

  Future<void> _pickMonth(GoalFormState state, GoalFormViewModel model) async {
    // A escolha devolve nulo quando a pessoa volta sem escolher; "Sem prazo"
    // precisa ser um valor.
    final options = [_noDeadline, ...model.months.map(_labelOf)];
    final picked = await context
        .coordinator(ledgerCoordinatorProvider)
        .pick<String>(
          title: 'Até quando',
          options: options,
          labelOf: (option) => option,
          selected: _labelOf(state.draft.byMonth),
        );
    if (picked == null) return;
    model.chooseMonth(
      model.months.where((month) => _labelOf(month) == picked).firstOrNull,
    );
  }

  Widget _close(GoalFormViewModel model) => CajuiButton(
    label: 'Encerrar a meta',
    variant: CajuiButtonVariant.ghost,
    onPressed: () => unawaited(model.close()),
  );

  Widget _footer(GoalFormState state, GoalFormViewModel model) => CajuiButton(
    label: 'Guardar',
    expand: true,
    loading: switch (state) {
      GoalFormEditing() => false,
      GoalFormSaving() || GoalFormSaved() => true,
    },
    onPressed: state.canSave ? () => unawaited(model.save()) : null,
  );
}
