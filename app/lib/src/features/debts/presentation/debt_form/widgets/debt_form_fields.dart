import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/presentation/installments_preview.dart';
import 'package:cajui/src/features/debts/presentation/debt_form/debt_draft.dart';
import 'package:cajui/src/features/debts/presentation/shared/debt_kind_label.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';

/// Os campos da dívida. Cada mudança devolve o rascunho inteiro.
class DebtFormFields extends StatefulWidget {
  /// Cria os campos com o [draft] de agora.
  const new({
    required this.draft,
    required this.nextIsThisMonth,
    required this.onChanged,
    this.preview,
    super.key,
  });

  /// O que já foi preenchido.
  final DebtDraft draft;

  /// Como a dívida fica; nulo enquanto falta o valor.
  final DebtProgress? preview;

  /// Se a próxima parcela vence neste mês.
  final bool nextIsThisMonth;

  /// Avisa o rascunho novo.
  final ValueChanged<DebtDraft> onChanged;

  @override
  State<DebtFormFields> createState() => _DebtFormFieldsState();
}

class _DebtFormFieldsState extends State<DebtFormFields> {
  late final _creditor = TextEditingController(text: widget.draft.creditor);
  late final _note = TextEditingController(text: widget.draft.note);

  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// Vence até o dia 31: o mês mais curto cobra no último dia dele.
  static const _lastDay = 31;
  static const _maxInstallments = 480;

  DebtDraft get _draft => widget.draft;

  @override
  void dispose() {
    _creditor.dispose();
    _note.dispose();
    super.dispose();
  }

  void _change(DebtDraft draft) => widget.onChanged(draft);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CajuiTextField(
        label: 'Para quem você deve',
        controller: _creditor,
        hint: 'Banco, loja, pessoa…',
        maxLength: DeviceFact.maxText,
        onChanged: (text) => _change(_draft.copyWith(creditor: text)),
      ),
      _gap,
      _whichKind(),
      _gap,
      if (_draft.isByBalance) ..._balanceFields() else ..._installmentFields(),
      _gap,
      CajuiTextField(
        label: 'Observação (opcional)',
        controller: _note,
        hint: 'Negociar à vista com desconto',
        maxLength: DeviceFact.maxText,
        onChanged: (text) => _change(_draft.copyWith(note: text)),
      ),
    ],
  );

  Widget _whichKind() => CajuiChipRow<DebtKind>(
    semanticLabel: 'Que tipo de dívida',
    options: [
      for (final kind in DebtKindLabel.choosable)
        (id: kind, label: DebtKindLabel.of(kind)),
    ],
    selected: _draft.kind,
    onSelected: (kind) => _change(_draft.copyWith(kind: kind)),
  );

  List<Widget> _installmentFields() => [
    CajuiAmountField(
      label: 'Valor de cada parcela',
      initialCents: _draft.amountCents,
      onChanged: (cents) => _change(_draft.copyWith(amountCents: cents)),
    ),
    _gap,
    CajuiStepper(
      label: 'Quantas parcelas ao todo',
      value: _draft.totalInstallments,
      min: 1,
      max: _maxInstallments,
      onChanged: (count) => _change(_draft.copyWith(totalInstallments: count)),
    ),
    _gap,
    CajuiStepper(
      label: 'Quantas já pagou',
      value: _draft.paidInstallments,
      max: _draft.totalInstallments,
      onChanged: (count) => _change(_draft.copyWith(paidInstallments: count)),
    ),
    _gap,
    _dueDay(),
    _gap,
    _whenIsNext(),
    _gap,
    InstallmentsPreview(widget.preview),
  ];

  List<Widget> _balanceFields() => [
    CajuiAmountField(
      label: 'Quanto ainda devo',
      initialCents: _draft.balanceCents,
      onChanged: (cents) => _change(_draft.copyWith(balanceCents: cents)),
    ),
    _gap,
    CajuiAmountField(
      label: 'Quanto pago por mês',
      helper: 'Zero se ainda não paga nada. O saldo cai sozinho a cada mês.',
      initialCents: _draft.amountCents,
      onChanged: (cents) => _change(_draft.copyWith(amountCents: cents)),
    ),
    _gap,
    _dueDay(),
  ];

  Widget _dueDay() => CajuiStepper(
    label: 'Vence no dia',
    value: _draft.dueDay,
    min: 1,
    max: _lastDay,
    onChanged: (day) => _change(_draft.copyWith(dueDay: day)),
  );

  Widget _whenIsNext() => CajuiChipRow<bool>(
    semanticLabel: 'Quando vence a próxima parcela',
    options: const [
      (id: true, label: 'A próxima é deste mês'),
      (id: false, label: 'É do mês que vem'),
    ],
    selected: widget.nextIsThisMonth,
    onSelected: (value) => _change(_draft.copyWith(nextIsThisMonth: value)),
  );
}
