import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_state.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O dízimo: um percentual da renda em dinheiro, que pode ser zero (regra 5
/// da planilha). Os valores mais comuns ficam em fichas, a um toque.
class TithePage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(titheViewModelProvider, (before, now) {
      if (now is TitheSaved && before is! TitheSaved) context.back();
    });
    final state = ref.watch(titheViewModelProvider);
    final theme = CajuiTheme.of(context);
    return CajuiScreen(
      title: 'Dízimo',
      onBack: context.back,
      children: [
        Text(
          'O dízimo sai da renda em dinheiro, antes do dia a dia. O vale não '
          'entra na conta.',
          style: theme.typography.body.copyWith(color: theme.colors.text.muted),
        ),
        const SizedBox(height: CajuiSpacing.lg),
        switch (state) {
          TitheChoosing(:final options) => _chips(ref, options),
          TitheSaved(:final options) => _chips(ref, options),
        },
      ],
    );
  }

  static Widget _chips(WidgetRef ref, List<TitheOption> options) => Wrap(
    spacing: CajuiSpacing.sm,
    runSpacing: CajuiSpacing.sm,
    children: [
      for (final option in options)
        CajuiChip(
          label: option.label,
          selected: option.selected,
          onSelected: (_) => unawaited(
            ref
                .read(titheViewModelProvider.notifier)
                .choose(option.basisPoints),
          ),
        ),
    ],
  );
}
