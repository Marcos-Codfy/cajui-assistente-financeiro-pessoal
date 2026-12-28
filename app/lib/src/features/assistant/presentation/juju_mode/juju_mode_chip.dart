import 'dart:async';

import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/assistant/application/juju_channel.dart';
import 'package:cajui/src/features/assistant/application/juju_mode_controller.dart';
import 'package:cajui/src/features/assistant/presentation/assistant_coordinator.dart';
import 'package:cajui/src/features/assistant/presentation/juju_mode/juju_mode_words.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A pílula com o modelo em uso na conversa; tocar abre a escolha.
class JujuModeChip extends ConsumerWidget {
  /// Cria a pílula da conversa [channel]. Sem [onPressed], o toque só abre a
  /// escolha.
  const new(this.channel, {this.onPressed, super.key});

  /// De qual conversa.
  final JujuChannel channel;

  /// O toque, quando a tela tem mais a fazer do que abrir a escolha.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(jujuModeProvider(channel));
    return CajuiPickerChip(
      label: mode.label,
      semanticLabel: '${channel.title}: ${mode.label}. Trocar',
      onPressed: onPressed ?? () => unawaited(_open(context)),
    );
  }

  Future<void> _open(BuildContext context) =>
      context.coordinator(assistantCoordinatorProvider).openJujuMode(channel);
}
