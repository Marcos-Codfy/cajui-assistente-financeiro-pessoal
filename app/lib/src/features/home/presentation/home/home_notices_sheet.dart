import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/home/presentation/home/home_state.dart';
import 'package:cajui/src/features/home/presentation/home/home_view_model.dart';
import 'package:cajui/src/features/home/presentation/home/widgets/home_notices.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os avisos do Painel, no painel que o sino abre por cima dos números.
class HomeNoticesSheet extends ConsumerWidget {
  /// Cria o painel de avisos.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeViewModelProvider);
    final model = ref.read(homeViewModelProvider.notifier);
    return CajuiSheet(
      title: 'Avisos',
      children: [
        if (state is HomeReady)
          for (final notice in HomeNotices.of(
            context,
            state,
            leave: context.back,
            onAccept: (suggestion) =>
                unawaited(model.acceptSuggestion(suggestion)),
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: CajuiSpacing.lg),
              child: notice,
            ),
      ],
    );
  }
}
