import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Quanto se gastou numa categoria, em dinheiro, e quanto tinha sido no
/// período anterior.
@immutable
final class CategoryChange {
  /// Cria a comparação.
  const new({
    required this.categoryId,
    required this.name,
    required this.amount,
    required this.before,
  });

  /// A diferença que vale mencionar: R$ 30 **e** 15% (RN-834).
  static const _minCents = 3000;
  static const _minPercent = 15;

  /// A categoria.
  final String categoryId;

  /// O nome dela.
  final String name;

  /// O gasto do período.
  final Money amount;

  /// O gasto do período anterior.
  final Money before;

  /// Quanto mudou; negativo quando caiu.
  Money get difference => amount - before;

  /// Se a mudança é grande o bastante para ser dita. Categoria que não
  /// existia antes não tem com o que comparar.
  bool get isRelevant {
    final gap = difference.cents.abs();
    return before.isPositive &&
        gap >= _minCents &&
        gap * 100 >= before.cents * _minPercent;
  }

  /// Se subiu o bastante para ser dito.
  bool get rose => isRelevant && difference.isPositive;
}
