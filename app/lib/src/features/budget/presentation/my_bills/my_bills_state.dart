import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados de "Minhas contas". A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class MyBillsState {
  const new();
}

/// O livro ainda está abrindo.
final class MyBillsLoading extends MyBillsState {
  /// Cria o estado de carregamento.
  const new();
}

/// O plano em vigor, pronto para as linhas da planilha.
final class MyBillsReady extends MyBillsState {
  /// Cria o estado com o plano [plan] e o que as linhas pedem.
  const new({
    required this.plan,
    required this.categories,
    required this.debts,
    required this.readOnly,
    required this.titheTitle,
  });

  /// O plano em vigor.
  final BudgetPlan plan;

  /// As categorias, para o nome de cada linha.
  final Map<String, Category> categories;

  /// As dívidas com saldo hoje, na ordem de quitação.
  final List<Debt> debts;

  /// Consulta pela web: mostra, sem abrir nada (RN-906).
  final bool readOnly;

  /// A frase do dízimo: "Não pago dízimo" ou "10% da renda em dinheiro".
  final String titheTitle;
}
