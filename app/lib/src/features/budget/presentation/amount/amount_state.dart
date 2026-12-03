import 'package:meta/meta.dart';

/// Os estados da tela de um valor só. A tela faz `switch` exaustivo sobre
/// eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class AmountState {
  const new();
}

/// A pessoa está digitando. [cents] é o que a tela devolve ao guardar.
final class AmountEditing extends AmountState {
  /// Cria o estado com o valor [cents] do campo.
  const new(this.cents);

  /// O valor do campo, em centavos.
  final int cents;
}
