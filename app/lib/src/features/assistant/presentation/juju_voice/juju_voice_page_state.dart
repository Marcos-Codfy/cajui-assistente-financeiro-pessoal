import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:design_system/design_system.dart';
import 'package:meta/meta.dart';

/// O que a tela "Voz da Juju" mostra.
@immutable
final class JujuVoicePageState {
  /// Cria o estado.
  const new({
    required this.status,
    required this.speaksAlways,
    required this.canInterrupt,
    required this.orb,
  });

  /// Em que pé está a voz escolhida.
  final JujuVoiceStatus status;

  /// Se ela fala também o que foi digitado.
  final bool speaksAlways;

  /// Se falar por cima faz ela parar.
  final bool canInterrupt;

  /// O visual do orbe na conversa por voz.
  final CajuiVoiceOrbStyle orb;
}
