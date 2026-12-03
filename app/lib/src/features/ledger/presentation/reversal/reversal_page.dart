import 'dart:async';

import 'package:cajui/src/core/errors/error_notice.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:cajui/src/features/ledger/presentation/reversal/reversal_state.dart';
import 'package:cajui/src/features/ledger/presentation/reversal/reversal_view_model.dart';
import 'package:cajui/src/features/ledger/presentation/shared/date_section.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Registrar que o dinheiro de uma compra voltou, inteiro ou em parte
/// (RN-209 a RN-211).
///
/// A tela já abre com o que ainda pode voltar: devolução inteira é o caso
/// comum, e sai em um toque. O limite quem confere é o domínio (RN-210).
class ReversalPage extends ConsumerWidget {
  /// Cria a tela para estornar [entry].
  const new({required this.entry, super.key});

  /// A compra de onde o dinheiro voltou.
  final Entry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reversalViewModelProvider(entry);
    ref.listen(provider, (_, now) => _closeWhenSaved(context, now));
    final model = ref.read(provider.notifier);
    return switch (ref.watch(provider)) {
      final ReversalEditing form => _form(context, model, form),
      // Gravado: a tela está fechando, e segue igual até sumir.
      ReversalSaved(:final form) => _form(context, model, form),
    };
  }

  static void _closeWhenSaved(BuildContext context, ReversalState now) {
    if (now is! ReversalSaved) return;
    CajuiFeedbackScope.of(context).saved();
    context.coordinator(ledgerCoordinatorProvider).close();
  }

  Widget _form(
    BuildContext context,
    ReversalViewModel model,
    ReversalEditing form,
  ) {
    const gap = SizedBox(height: CajuiSpacing.lg);
    return CajuiScreen(
      title: 'Registrar estorno',
      onBack: context.back,
      footer: _footer(model, form),
      children: [
        _Explanation(entry: entry),
        gap,
        if (form.isSplit) ...[_whichMethod(model, form), gap],
        CajuiAmountField(
          key: ValueKey(('reversal', form.methodId, form.revision)),
          label: 'Quanto voltou',
          initialCents: form.cents,
          onChanged: model.changeAmount,
        ),
        gap,
        DateSection(
          selected: form.on,
          today: form.today,
          onChanged: model.changeDay,
        ),
      ],
    );
  }

  /// Em pagamento dividido, por onde o dinheiro voltou: o estorno volta pela
  /// mesma forma de pagamento da linha (RN-211).
  static Widget _whichMethod(ReversalViewModel model, ReversalEditing form) =>
      Wrap(
        spacing: CajuiSpacing.sm,
        runSpacing: CajuiSpacing.sm,
        children: [
          for (final method in form.methods)
            CajuiChip(
              label: method.label,
              selected: form.methodId == method.id,
              onSelected: (_) => model.chooseMethod(method.id),
            ),
        ],
      );

  static Widget _footer(ReversalViewModel model, ReversalEditing form) {
    final problem = form.problem;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null) ...[
          ErrorNotice(
            error: problem,
            onAction: (index) => model.resolve(problem.code, index),
          ),
          const SizedBox(height: CajuiSpacing.md),
        ],
        CajuiButton(
          label: 'Registrar estorno',
          expand: true,
          loading: form.saving,
          onPressed: form.canSave ? () => unawaited(model.save()) : null,
        ),
      ],
    );
  }
}

class _Explanation extends StatelessWidget {
  const new({required this.entry});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final theme = CajuiTheme.of(context);
    return Text(
      'O estorno não mexe na compra de "${entry.description}": ele desconta '
      'do gasto no mês em que o dinheiro voltou, e volta pela mesma forma de '
      'pagamento.',
      style: theme.typography.body.copyWith(color: theme.colors.text.muted),
    );
  }
}
