import 'dart:async';

import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/ledger/presentation/shared/date_section.dart';

import 'package:cajui/src/features/money/presentation/pay/pay_form.dart';
import 'package:cajui/src/features/money/presentation/pay/pay_state.dart';
import 'package:cajui/src/features/money/presentation/pay/pay_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Paguei": confere o valor, por onde saiu e o dia, e só então a conta sai
/// do saldo (RN-1133).
class PayPage extends ConsumerWidget {
  /// Cria a tela do pagamento de [item].
  const new({required this.item, super.key});

  /// A conta, a parcela, a fatura ou o dízimo.
  final Obligation item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = payViewModelProvider(item);
    ref.listen(provider, (before, now) {
      if (now is! PaySaved || before is PaySaved) return;
      CajuiFeedbackScope.of(context).saved();
      context.back();
    });
    final state = ref.watch(provider);
    final model = ref.read(provider.notifier);
    return CajuiScreen(
      title: 'Paguei ${item.name}',
      onBack: context.back,
      footer: _footer(state, model),
      children: _fields(state, model),
    );
  }

  List<Widget> _fields(PayState state, PayViewModel model) {
    const gap = SizedBox(height: CajuiSpacing.lg);
    return [
      ..._problem(state),
      ..._likely(state, model),
      CajuiAmountField(
        label: 'Quanto você pagou',
        initialCents: state.form.cents,
        onChanged: model.changeAmount,
      ),
      // A fatura não vira lançamento: por onde ela saiu não muda nada.
      if (item.kind != ObligationKind.statement) ...[
        gap,
        _methods(state.form, model),
      ],
      gap,
      DateSection(
        selected: state.form.on,
        today: state.form.today,
        onChanged: model.chooseDay,
      ),
    ];
  }

  Widget _footer(PayState state, PayViewModel model) => CajuiButton(
    label: 'Paguei',
    icon: CajuiIconData.check,
    expand: true,
    loading: switch (state) {
      PayEditing() => false,
      PaySaving() || PaySaved() => true,
    },
    onPressed: state.canSave ? () => unawaited(model.save()) : null,
  );

  static List<Widget> _problem(PayState state) {
    if (state case PayEditing(problem: final problem?)) {
      return [
        CajuiNotice(what: FailurePresenter.present(problem).text.message),
        const SizedBox(height: CajuiSpacing.lg),
      ];
    }
    return const [];
  }

  /// "É este?": o gasto que parece ser o pagamento. Confirmar não lança de
  /// novo, e é o que evita descontar a mesma conta duas vezes (RN-1135).
  static List<Widget> _likely(PayState state, PayViewModel model) {
    final entry = state.form.likely;
    if (entry == null) return const [];
    return [
      CajuiNotice(
        intent: CajuiNoticeIntent.info,
        what: 'Já existe um lançamento parecido.',
        meaning:
            // O mês abreviado já leva ponto: a data não fecha a frase.
            '${entry.description}, em ${DateLabels.dayMonth(entry.occurredOn)}, '
            '${BrlFormatter.format(entry.amount.cents)}. Se for este '
            'pagamento, ele já saiu do saldo.',
        primaryAction: CajuiNoticeAction(
          label: 'É este',
          onPressed: () => unawaited(model.confirmLikely()),
        ),
      ),
      const SizedBox(height: CajuiSpacing.lg),
    ];
  }

  static Widget _methods(PayForm form, PayViewModel model) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final method in form.methods)
        CajuiChip(
          label: method.name,
          selected: form.method?.id == method.id,
          onSelected: (_) => model.chooseMethod(method),
        ),
    ],
  );
}
