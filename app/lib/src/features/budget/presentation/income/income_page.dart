import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/income/income_state.dart';
import 'package:cajui/src/features/budget/presentation/income/income_view_model.dart';
import 'package:cajui/src/features/budget/presentation/shared/income_twin_notice.dart';
import 'package:cajui/src/features/ledger/presentation/shared/date_section.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Registrar uma renda recebida: o salário, o crédito do vale, uma entrada
/// avulsa.
///
/// Recebimento **não é lançamento** (RN-132): não tem categoria e nunca se
/// compensa com um gasto. E as duas moedas ficam separadas desde aqui — a
/// primeira escolha da tela é em qual delas o valor entrou (RN-111).
class IncomePage extends ConsumerStatefulWidget {
  /// Cria a tela. [tender] é a moeda que já vem marcada.
  const new({this.tender = Tender.cash, super.key});

  /// A moeda marcada ao abrir.
  final Tender tender;

  @override
  ConsumerState<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends ConsumerState<IncomePage> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  IncomeViewModel get _viewModel =>
      ref.read(incomeViewModelProvider(widget.tender).notifier);

  void _closeWhenSaved(IncomeState? before, IncomeState now) {
    if (now is! IncomeSaved || before is IncomeSaved) return;
    CajuiFeedbackScope.of(context).saved();
    context.back();
  }

  @override
  Widget build(BuildContext context) {
    final provider = incomeViewModelProvider(widget.tender);
    ref.listen(provider, _closeWhenSaved);
    final state = ref.watch(provider);
    const gap = SizedBox(height: CajuiSpacing.lg);
    return CajuiScreen(
      title: 'Registrar recebimento',
      onBack: context.back,
      footer: _footer(state),
      children: [
        _whichTender(state.form),
        gap,
        if (state.form.twin case final twin?) ...[IncomeTwinNotice(twin), gap],
        CajuiAmountField(
          label: 'Quanto entrou',
          onChanged: _viewModel.changeAmount,
        ),
        if (state.showsKind) ...[gap, ..._whichKind(state)],
        gap,
        DateSection(
          selected: state.form.receivedOn,
          today: state.form.today,
          onChanged: _viewModel.chooseDay,
        ),
      ],
    );
  }

  /// O botão liga com valor, e segura o segundo toque enquanto grava.
  Widget _footer(IncomeState state) => CajuiButton(
    label: state.form.twin == null ? 'Registrar' : 'É outro, registrar',
    expand: true,
    loading: switch (state) {
      IncomeEditing() => false,
      IncomeSaving() || IncomeSaved() => true,
    },
    onPressed: state.canSave
        ? () => unawaited(_viewModel.save(note: _note.text))
        : null,
  );

  Widget _whichTender(IncomeForm form) => Wrap(
    spacing: CajuiSpacing.sm,
    children: [
      CajuiChip(
        label: 'Em dinheiro',
        selected: form.tender == Tender.cash,
        onSelected: (_) => _viewModel.chooseTender(Tender.cash),
      ),
      CajuiChip(
        label: 'No vale alimentação',
        selected: form.tender == Tender.mealVoucher,
        onSelected: (_) => _viewModel.chooseTender(Tender.mealVoucher),
      ),
    ],
  );

  /// Só em dinheiro: o salário de alguém troca o valor esperado pelo
  /// recebido neste mês (RN-131); a entrada avulsa — o extra do mês — conta
  /// só agora, e nunca é projetada para os meses seguintes (RN-133).
  List<Widget> _whichKind(IncomeState state) => [
    Wrap(
      spacing: CajuiSpacing.sm,
      runSpacing: CajuiSpacing.sm,
      children: [
        for (final salary in state.form.salaries)
          CajuiChip(
            label: 'Salário · ${salary.name}',
            selected: state.form.salaryId == salary.id,
            onSelected: (_) => _viewModel.chooseSalary(salary.id),
          ),
        _oneOff(state.form, 'Dinheiro extra', balance: false),
        _oneOff(state.form, 'Saldo da conta', balance: true),
      ],
    ),
    if (state.showsNote) ...[
      const SizedBox(height: CajuiSpacing.lg),
      CajuiTextField(
        label: 'O que foi (opcional)',
        hint: 'Venda, presente, reembolso',
        controller: _note,
      ),
    ],
  ];

  /// A entrada avulsa: o extra do mês, ou o saldo que já estava na conta.
  Widget _oneOff(IncomeForm form, String label, {required bool balance}) =>
      CajuiChip(
        label: label,
        selected: form.salaryId == null && form.balance == balance,
        onSelected: (_) => _viewModel.chooseOneOff(balance: balance),
      );
}
