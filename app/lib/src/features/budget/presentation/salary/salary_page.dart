import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/salary/salary_state.dart';
import 'package:cajui/src/features/budget/presentation/salary/salary_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O salário de uma pessoa da casa: quem, quanto e em que dia cai (regra 4
/// da planilha). O recebido, quando registrado, substitui o esperado no mês.
class SalaryPage extends ConsumerStatefulWidget {
  /// Cria a tela do salário [salary]; `null` cria um novo.
  const new({this.salary, super.key});

  /// O salário que está sendo mudado, ou `null`.
  final IncomeSource? salary;

  @override
  ConsumerState<SalaryPage> createState() => _SalaryPageState();
}

class _SalaryPageState extends ConsumerState<SalaryPage> {
  late final _name = TextEditingController(text: widget.salary?.name);
  late final _day = TextEditingController(
    text: '${widget.salary?.expectedDay ?? 5}',
  );
  late int _cents = widget.salary?.expectedAmount.cents ?? 0;

  @override
  void dispose() {
    _name.dispose();
    _day.dispose();
    super.dispose();
  }

  int? get _payDay {
    final day = int.tryParse(_day.text);
    return day == null || day < 1 || day > 31 ? null : day;
  }

  void _closeWhenSaved(SalaryState? before, SalaryState now) {
    if (now is SalarySaved && before is! SalarySaved) context.back();
  }

  SalaryViewModel get _viewModel => ref.read(salaryViewModelProvider.notifier);

  void _save(int payDay) => unawaited(
    _viewModel.save((
      id: widget.salary?.id,
      name: _name.text,
      cents: _cents,
      payDay: payDay,
    )),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(salaryViewModelProvider, _closeWhenSaved);
    final saving = switch (ref.watch(salaryViewModelProvider)) {
      SalaryEditing() => false,
      SalarySaving() || SalarySaved() => true,
    };
    return CajuiScreen(
      title: widget.salary?.name ?? 'Novo salário',
      onBack: context.back,
      footer: _footer(saving: saving),
      children: _fields(),
    );
  }

  List<Widget> _fields() => [
    CajuiTextField(
      label: 'De quem',
      controller: _name,
      hint: 'Meu salário, salário da esposa',
      maxLength: BudgetPlanCodec.maxName,
      onChanged: (_) => setState(() {}),
    ),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiAmountField(
      label: 'Quanto entra por mês',
      initialCents: _cents,
      helper: 'Só o que é certo receber',
      onChanged: (cents) => setState(() => _cents = cents),
    ),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiTextField(
      label: 'Dia em que cai',
      controller: _day,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      error: _payDay == null ? 'Um dia de 1 a 31' : null,
      onChanged: (_) => setState(() {}),
    ),
  ];

  Widget _footer({required bool saving}) {
    final salary = widget.salary;
    final day = _payDay;
    final canSave = !saving && _name.text.trim().isNotEmpty && day != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiButton(
          label: 'Salvar',
          expand: true,
          onPressed: canSave ? () => _save(day) : null,
        ),
        if (salary != null)
          CajuiButton(
            label: 'Tirar este salário',
            variant: CajuiButtonVariant.ghost,
            expand: true,
            onPressed: saving
                ? null
                : () => unawaited(_viewModel.remove(salary.id)),
          ),
      ],
    );
  }
}
