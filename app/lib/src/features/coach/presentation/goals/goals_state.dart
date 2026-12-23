import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados das metas. A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class GoalsState {
  const new();
}

/// O livro ainda está abrindo.
final class GoalsLoading extends GoalsState {
  /// Cria o estado de carregamento.
  const new();
}

/// As metas abertas; a lista vazia é o convite para criar a primeira.
final class GoalsReady extends GoalsState {
  /// Cria o estado com [goals], vistas em [month].
  const new({required this.goals, required this.month, required this.readOnly});

  /// As metas com o andamento de cada uma.
  final List<GoalProgress> goals;

  /// O mês de hoje, de onde sai o quanto guardar por mês.
  final BudgetMonth month;

  /// Consulta pela web: mostra, mas não grava (RN-906).
  final bool readOnly;
}
