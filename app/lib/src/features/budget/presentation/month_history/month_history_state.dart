import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do "Mês a mês". A tela faz `switch` exaustivo sobre eles
/// (ADR-002).
@immutable
sealed class MonthHistoryState {
  const new();
}

/// Ainda não há mês com movimento.
final class MonthHistoryEmpty extends MonthHistoryState {
  /// Cria o estado vazio.
  const new();
}

/// Os meses, do mais novo ao mais antigo, com as contas feitas pelo domínio.
final class MonthHistoryReady extends MonthHistoryState {
  /// Cria o estado de [history].
  const new({
    required this.history,
    required this.current,
    required this.selected,
    required this.streak,
    required this.toPay,
  });

  /// Quantos meses no positivo formam a meta (RN-1162).
  static const goal = 3;

  /// Os meses, do mais novo ao mais antigo.
  final List<MonthRecord> history;

  /// O mês de hoje, que ainda está correndo.
  final BudgetMonth current;

  /// O mês escolhido no gráfico, com o que dizer dele.
  final MonthFeedback selected;

  /// Quantos meses seguidos fecharam no positivo.
  final int streak;

  /// O que falta pagar no mês de hoje.
  final Money toPay;

  /// Um mês só não tem com o que comparar.
  bool get showsChart => history.length > 1;

  /// Se o mês escolhido ainda está correndo.
  bool get isRunning => selected.record.month == current;
}
