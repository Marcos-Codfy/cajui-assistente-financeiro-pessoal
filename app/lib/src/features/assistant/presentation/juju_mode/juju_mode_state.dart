import 'package:api_contract/api_contract.dart';
import 'package:meta/meta.dart';

/// Os estados da tela do modo da Juju.
@immutable
sealed class JujuModeState {
  const new();
}

/// O modo em uso e os que dá para escolher.
final class JujuModeChoosing extends JujuModeState {
  /// Cria o estado com o modo em uso.
  const new({required this.current, required this.options});

  /// O modo em uso.
  final JujuMode current;

  /// Os modos, na ordem da lista.
  final List<JujuMode> options;
}
