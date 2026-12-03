import 'package:meta/meta.dart';

/// Os estados da tela do salário. A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class SalaryState {
  const new();
}

/// A pessoa está preenchendo.
final class SalaryEditing extends SalaryState {
  /// Cria o estado de edição.
  const new();
}

/// O plano está sendo gravado. Os botões seguram o segundo toque.
final class SalarySaving extends SalaryState {
  /// Cria o estado de gravação.
  const new();
}

/// Gravado — o salário salvo ou tirado. A tela fecha.
final class SalarySaved extends SalaryState {
  /// Cria o estado final.
  const new();
}
