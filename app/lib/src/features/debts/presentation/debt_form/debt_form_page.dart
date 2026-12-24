import 'dart:async';

import 'package:cajui/src/core/errors/error_notice.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_draft.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_form_state.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_form_view_model.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/widgets/debt_form_fields.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cadastrar ou corrigir uma dívida: para quem, quanto por mês, quantas
/// parcelas, quantas já foram e o dia. O resto a tela conta sozinha.
class DebtFormPage extends ConsumerStatefulWidget {
  /// Cria a tela; com [editing], abre para corrigir.
  const new({this.editing, super.key});

  /// A dívida a corrigir; nulo num cadastro novo.
  final DebtProgress? editing;

  @override
  ConsumerState<DebtFormPage> createState() => _DebtFormPageState();
}

class _DebtFormPageState extends ConsumerState<DebtFormPage> {
  late DebtDraft _draft;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    _draft = editing == null
        ? const DebtDraft()
        : DebtDraft.correcting(editing, ref.read(todayProvider));
  }

  void _closeWhenSaved(DebtFormState? before, DebtFormState now) {
    switch (now) {
      case DebtFormSaved():
        CajuiFeedbackScope.of(context).saved();
        context.back();
      case DebtFormRemoved():
        // `true` diz à tela da dívida, embaixo, que ela não existe mais.
        context.navigator.pop(true);
      case DebtFormEditing() || DebtFormSaving():
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(debtFormProvider, _closeWhenSaved);
    final form = ref.watch(debtFormProvider);
    final model = ref.read(debtFormProvider.notifier);
    return CajuiScreen(
      title: widget.editing == null ? 'Cadastrar dívida' : 'Corrigir dívida',
      onBack: context.back,
      footer: _footer(form, model),
      children: [
        DebtFormFields(
          draft: _draft,
          preview: model.preview(_draft),
          nextIsThisMonth: model.nextIsThisMonth(_draft),
          onChanged: (draft) => setState(() => _draft = draft),
        ),
        if (_draft.replacing case final debt?) ...[
          const SizedBox(height: CajuiSpacing.lg),
          CajuiButton(
            label: 'Apagar dívida',
            icon: CajuiIconData.trash,
            variant: CajuiButtonVariant.ghost,
            expand: true,
            onPressed: () => unawaited(model.remove(debt)),
          ),
        ],
      ],
    );
  }

  Widget _footer(DebtFormState form, DebtFormViewModel model) {
    final problem = form is DebtFormEditing ? form.problem : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null) ...[
          ErrorNotice(error: problem, onAction: (_) => model.dismissProblem()),
          const SizedBox(height: CajuiSpacing.md),
        ],
        CajuiButton(
          label: 'Guardar',
          expand: true,
          loading: form is DebtFormSaving,
          onPressed: _draft.isComplete
              ? () => unawaited(model.save(_draft))
              : null,
        ),
      ],
    );
  }
}
