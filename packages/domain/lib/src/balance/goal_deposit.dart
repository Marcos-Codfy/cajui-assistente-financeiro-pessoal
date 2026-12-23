import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Dinheiro guardado para uma meta, ou tirado dela (RN-1141).
///
/// Guardar tira do saldo: o dinheiro foi para a caixinha ou a poupança, e
/// não está mais na conta do dia a dia. Tirar da meta, com valor negativo,
/// devolve.
@immutable
final class GoalDeposit {
  /// Cria o depósito [id] na meta [goalId].
  const new({
    required this.id,
    required this.goalId,
    required this.amount,
    required this.on,
  });

  /// O identificador.
  final String id;

  /// A meta.
  final String goalId;

  /// Quanto foi guardado; negativo quando voltou para a conta.
  final Money amount;

  /// O dia.
  final LocalDate on;
}
