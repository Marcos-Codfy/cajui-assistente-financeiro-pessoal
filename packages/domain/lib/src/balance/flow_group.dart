import 'package:domain/src/ledger/block.dart';
import 'package:domain/src/ledger/category.dart';

/// Os grupos do "Para onde foi": poucos, para caberem num olhar (RN-1160).
enum FlowGroup {
  /// Contas que vêm todo mês.
  fixed,

  /// Assinaturas.
  subscription,

  /// Comida para casa: mercado, feira, açougue, padaria.
  groceries,

  /// O resto do dia a dia.
  daily,

  /// Dívidas e parcelas.
  debt,

  /// O que foi pago na fatura além das compras lançadas.
  cardUndetailed,

  /// Dinheiro guardado numa meta.
  savings;

  /// O grupo de [category]; sem categoria conhecida, é dia a dia.
  static FlowGroup of(Category? category) => switch (category?.block) {
    Block.fixed => fixed,
    Block.subscription => subscription,
    Block.debt => debt,
    _ => _isGroceries(category) ? groceries : daily,
  };

  // Restaurante também é "comida" no catálogo, mas é escolha do dia, e não
  // compra de casa: fica com o dia a dia.
  static bool _isGroceries(Category? category) =>
      category != null &&
      category.groupId == 'food' &&
      category.id != 'eating-out';
}
