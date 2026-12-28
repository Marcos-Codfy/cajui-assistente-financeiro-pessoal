import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A linha de Ajustes do modo da Juju: diz o que está em uso e abre a tela.
class JujuModeRow extends ConsumerWidget {
  /// Cria a linha.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => CajuiListRow(
    title: 'Modo da Juju',
    subtitle:
        '${ref.watch(jujuModeProvider).label}. Mais rápida, mais completa ou '
        'automática',
    trailing: const CajuiIcon(CajuiIconData.chevronRight),
    semanticLabel: 'Modo da Juju, abrir',
    onPressed: () =>
        context.coordinator(assistantCoordinatorProvider).openJujuMode(),
  );
}
