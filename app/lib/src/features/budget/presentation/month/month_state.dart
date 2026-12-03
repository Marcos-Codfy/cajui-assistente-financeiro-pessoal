import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do "Meu mês". A tela faz `switch` exaustivo sobre eles: estado
/// novo sem desenho não compila (ADR-002).
@immutable
sealed class MonthState {
  const new();
}

/// O livro ainda está abrindo.
final class MonthLoading extends MonthState {
  /// Cria o estado de carregamento.
  const new();
}

/// O mês, com as contas já feitas pelo domínio (`MonthBudget`, `MonthBills`).
final class MonthReady extends MonthState {
  /// Cria o estado do mês [budget].
  const new({
    required this.budget,
    required this.categories,
    required this.cashSubtitle,
    required this.bills,
    required this.today,
  });

  /// O mês: o que entra, o que sai e o que sobra.
  final MonthBudget budget;

  /// As categorias, para dar nome a cada linha.
  final Map<String, Category> categories;

  /// De onde vem o dinheiro do mês: os salários do plano, ou as entradas.
  final String cashSubtitle;

  /// Os vencimentos do mês, pagos e a pagar, por data.
  final List<MonthBill> bills;

  /// Hoje, para dizer qual conta a pagar já venceu.
  final LocalDate today;
}
