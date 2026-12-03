import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados da tela de uma linha de "Minhas contas". A tela faz `switch`
/// exaustivo sobre eles: estado novo sem desenho não compila (ADR-002).
@immutable
sealed class BillLineState {
  const new({required this.categories, required this.methods});

  /// As categorias do livro, para as fichas do tipo de gasto.
  final List<Category> categories;

  /// As formas de pagamento, com os cartões, para as fichas de onde se paga.
  final List<PaymentMethod> methods;
}

/// A pessoa está preenchendo.
final class BillLineEditing extends BillLineState {
  /// Cria o estado de edição com as escolhas do livro.
  const new({required super.categories, required super.methods});
}

/// O plano está sendo gravado. Os botões seguram o segundo toque.
final class BillLineSaving extends BillLineState {
  /// Cria o estado de gravação.
  const new({required super.categories, required super.methods});
}

/// Gravado — a linha salva ou tirada. A tela fecha.
final class BillLineSaved extends BillLineState {
  /// Cria o estado final.
  const new({required super.categories, required super.methods});
}
