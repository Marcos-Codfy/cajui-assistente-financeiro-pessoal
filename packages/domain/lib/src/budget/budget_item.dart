import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Uma categoria do mês: o previsto em "Minhas contas" e o gasto de verdade,
/// lado a lado. Um nunca substitui o outro (RN-1138).
@immutable
final class BudgetItem {
  /// Cria o item.
  const new({
    required this.categoryId,
    required this.block,
    required this.planned,
    required this.spent,
  });

  /// A categoria.
  final String categoryId;

  /// O grupo do mês em que ela entra.
  final Block block;

  /// O previsto, somando as linhas da categoria.
  final Money planned;

  /// O gasto de verdade, nas duas moedas.
  final Money spent;

  /// Quanto ainda cabe no previsto; zero quando o gasto já passou.
  Money get leftInPlan => (planned - spent).orZeroIfNegative;
}
