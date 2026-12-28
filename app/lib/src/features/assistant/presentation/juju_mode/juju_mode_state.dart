import 'package:api_contract/api_contract.dart';
import 'package:meta/meta.dart';

/// Os estados da escolha do modelo da Juju.
@immutable
sealed class JujuModeState {
  const new();
}

/// O modelo em uso e os que dá para escolher.
final class JujuModeChoosing extends JujuModeState {
  /// Cria o estado com o modelo em uso.
  const new({
    required this.current,
    required this.standard,
    required this.options,
  });

  /// O modelo em uso.
  final JujuMode current;

  /// O de fábrica nesta conversa.
  final JujuMode standard;

  /// Os modelos, na ordem da lista.
  final List<JujuMode> options;
}
