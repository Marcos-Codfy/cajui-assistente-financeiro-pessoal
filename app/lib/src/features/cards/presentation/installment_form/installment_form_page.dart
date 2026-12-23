import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_notice.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/installments_preview.dart';
import 'package:cajui/src/features/cards/application/card_installments_service.dart';
import 'package:cajui/src/features/cards/presentation/installment_form/installment_form_state.dart';
import 'package:cajui/src/features/cards/presentation/installment_form/installment_form_view_model.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Incluir ou corrigir uma compra parcelada que já vinha no cartão: "a TV
/// está na 4 de 10".
class InstallmentFormPage extends ConsumerStatefulWidget {
  /// Cria a tela do [card]; com [editing], abre para corrigir.
  const new({required this.card, this.editing, super.key});

  /// O cartão em que a parcela é cobrada.
  final CreditCard card;

  /// A parcela a corrigir; nula num cadastro novo.
  final Debt? editing;

  @override
  ConsumerState<InstallmentFormPage> createState() =>
      _InstallmentFormPageState();
}

class _InstallmentFormPageState extends ConsumerState<InstallmentFormPage> {
  final _description = TextEditingController();
  int _cents = 0;
  int _total = 10;
  int _next = 1;

  static const _gap = SizedBox(height: CajuiSpacing.lg);

  /// O maior parcelamento que um cartão costuma fazer, com folga.
  static const _maxInstallments = 60;

  @override
  void initState() {
    super.initState();
    final debt = widget.editing;
    if (debt == null) return;
    _description.text = debt.creditor;
    _cents = debt.installmentAmount.cents;
    _total = debt.totalInstallments;
    _next = CardInstallmentInProgress.nextNumberOf(
      debt,
      card: widget.card,
      today: ref.read(todayProvider),
    );
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  CardInstallmentDraft get _draft => (
    replacing: widget.editing,
    description: _description.text,
    amountCents: _cents,
    total: _total,
    nextNumber: _next,
  );

  bool get _isComplete => _description.text.trim().isNotEmpty && _cents > 0;

  String get _alreadyPaid => switch (_next) {
    1 => 'é a primeira',
    2 => '1 já foi paga',
    _ => '${_next - 1} já foram pagas',
  };

  void _closeWhenSaved(InstallmentFormState? _, InstallmentFormState now) {
    if (now is! InstallmentFormSaved) return;
    CajuiFeedbackScope.of(context).saved();
    context.back();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(installmentFormProvider, _closeWhenSaved);
    final form = ref.watch(installmentFormProvider);
    final model = ref.read(installmentFormProvider.notifier);
    return CajuiScreen(
      title: widget.editing == null ? 'Incluir parcela' : 'Corrigir parcela',
      overline: widget.card.name,
      onBack: context.back,
      footer: _footer(form, model),
      children: [
        ..._fields(),
        _gap,
        InstallmentsPreview(model.preview(widget.card, _draft)),
        if (widget.editing case final debt?) ...[
          _gap,
          CajuiButton(
            label: 'Apagar parcela',
            icon: CajuiIconData.trash,
            variant: CajuiButtonVariant.ghost,
            expand: true,
            onPressed: () => unawaited(model.remove(debt)),
          ),
        ],
      ],
    );
  }

  List<Widget> _fields() => [
    CajuiTextField(
      label: 'O que você comprou',
      hint: 'TV, celular, passagem…',
      controller: _description,
      maxLength: DeviceFact.maxText,
      onChanged: (_) => setState(() {}),
    ),
    _gap,
    CajuiAmountField(
      label: 'Valor de cada parcela',
      initialCents: _cents,
      onChanged: (cents) => setState(() => _cents = cents),
    ),
    _gap,
    ..._counts(),
  ];

  List<Widget> _counts() => [
    CajuiStepper(
      label: 'Quantas parcelas ao todo',
      value: _total,
      min: 1,
      max: _maxInstallments,
      onChanged: (count) => setState(() {
        _total = count;
        if (_next > count) _next = count;
      }),
    ),
    _gap,
    CajuiStepper(
      label: 'Qual vem na próxima fatura',
      helper: _alreadyPaid,
      value: _next,
      min: 1,
      max: _total,
      onChanged: (number) => setState(() => _next = number),
    ),
  ];

  Widget _footer(InstallmentFormState form, InstallmentFormViewModel model) {
    final problem = form is InstallmentFormEditing ? form.problem : null;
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
          loading: form is InstallmentFormSaving,
          onPressed: _isComplete
              ? () => unawaited(model.save(widget.card, _draft))
              : null,
        ),
      ],
    );
  }
}
