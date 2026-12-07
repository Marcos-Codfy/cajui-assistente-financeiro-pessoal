import 'package:design_system/design_system.dart';
import 'package:meta/meta.dart';

/// Os estados da tela do visual do orbe (07/12/2026). A tela faz `switch`
/// exaustivo sobre eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class VoiceOrbLookState {
  const new();
}

/// O desenho em uso e os que dá para escolher, na ordem da lista.
final class VoiceOrbLookChoosing extends VoiceOrbLookState {
  /// Cria o estado com o desenho em uso.
  const new({required this.current, required this.options});

  /// O desenho em uso, que a prévia mostra.
  final CajuiVoiceOrbStyle current;

  /// Os desenhos, o padrão primeiro.
  final List<CajuiVoiceOrbStyle> options;
}
