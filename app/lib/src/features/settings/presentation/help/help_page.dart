import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/settings/presentation/help/help_state.dart';
import 'package:cajui/src/features/settings/presentation/help/help_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Como o Cajui conta": o que é cada número do app, em poucas linhas
/// (27/11/2026, heurística de ajuda e documentação).
///
/// Cada assunto abre e fecha sozinho: quem chegou com uma dúvida lê só a
/// dela, sem rolar um manual.
class HelpPage extends ConsumerWidget {
  /// Cria a tela de ajuda.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = CajuiTheme.of(context);
    final muted = theme.typography.body.copyWith(
      color: theme.colors.text.muted,
    );
    final state = ref.watch(helpViewModelProvider);
    return CajuiScreen(
      title: 'Como o Cajui conta',
      onBack: context.back,
      children: switch (state) {
        HelpReady(:final intro, :final topics) => [
          Text(intro, style: muted),
          const SizedBox(height: CajuiSpacing.lg),
          for (final topic in topics)
            CajuiDisclosure(
              title: topic.title,
              children: [Text(topic.text, style: muted)],
            ),
        ],
      },
    );
  }
}
