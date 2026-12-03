import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/bill_line_state.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/bill_line_view_model.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/widgets/bill_line_choices.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uma linha de "Minhas contas": o que é, quanto por mês, em que grupo, de
/// que tipo de gasto, onde se paga e uma observação — as colunas da planilha.
class BillLinePage extends ConsumerStatefulWidget {
  /// Cria a tela da linha [line] do grupo [group]; `null` cria uma nova.
  const new({required this.group, this.line, super.key});

  /// O grupo em que a linha começa.
  final LineGroup group;

  /// A linha que está sendo mudada, ou `null`.
  final BudgetLine? line;

  @override
  ConsumerState<BillLinePage> createState() => _BillLinePageState();
}

class _BillLinePageState extends ConsumerState<BillLinePage> {
  late final _name = TextEditingController(text: widget.line?.name);
  late final _note = TextEditingController(text: widget.line?.note);
  late int _cents = widget.line?.amount.cents ?? 0;
  late LineGroup _group = widget.line?.group ?? widget.group;
  late String? _category = widget.line?.categoryId;
  late String? _method = widget.line?.paymentMethodId;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  void _closeWhenSaved(BillLineState? before, BillLineState now) {
    if (now is BillLineSaved && before is! BillLineSaved) context.back();
  }

  BillLineViewModel get _viewModel =>
      ref.read(billLineViewModelProvider.notifier);

  void _save(String categoryId) => unawaited(
    _viewModel.save((
      id: widget.line?.id,
      name: _name.text,
      cents: _cents,
      group: _group,
      categoryId: categoryId,
      methodId: _method,
      note: _note.text,
      dueDay: widget.line?.dueDay,
    )),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(billLineViewModelProvider, _closeWhenSaved);
    final state = ref.watch(billLineViewModelProvider);
    final choices = BillLineChoices(
      categories: state.categories,
      methods: state.methods,
    );
    final category = choices.categoryFor(_group, _category);
    final saving = switch (state) {
      BillLineEditing() => false,
      BillLineSaving() || BillLineSaved() => true,
    };
    return CajuiScreen(
      title: widget.line == null ? 'Nova conta' : widget.line!.name,
      onBack: context.back,
      footer: _footer(category, saving: saving),
      children: _fields(choices, category),
    );
  }

  List<Widget> _fields(BillLineChoices choices, String? category) => [
    CajuiTextField(
      label: 'O que é',
      controller: _name,
      hint: 'Aluguel, Claude, Uber',
      maxLength: BudgetPlanCodec.maxName,
      onChanged: (_) => setState(() {}),
    ),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiAmountField(
      label: 'Quanto por mês',
      initialCents: _cents,
      helper: 'Se varia, use o maior. Zero conta só o que for gasto.',
      onChanged: (cents) => setState(() => _cents = cents),
    ),
    const SizedBox(height: CajuiSpacing.lg),
    ...choices.groups(_group, (group) => setState(() => _group = group)),
    ...choices.categoriesOf(_group, category, (id) {
      setState(() => _category = id);
    }),
    ...choices.payments(_method, (id) => setState(() => _method = id)),
    const SizedBox(height: CajuiSpacing.lg),
    CajuiTextField(
      label: 'Observação',
      controller: _note,
      maxLength: BudgetPlanCodec.maxNote,
    ),
  ];

  Widget _footer(String? category, {required bool saving}) {
    final line = widget.line;
    final canSave = !saving && _name.text.trim().isNotEmpty && category != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CajuiButton(
          label: 'Salvar',
          expand: true,
          onPressed: canSave ? () => _save(category) : null,
        ),
        if (line != null)
          CajuiButton(
            label: 'Tirar esta conta',
            variant: CajuiButtonVariant.ghost,
            expand: true,
            onPressed: saving
                ? null
                : () => unawaited(_viewModel.delete(line.id)),
          ),
      ],
    );
  }
}
