import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Uma meta de guardar dinheiro: "reserva de emergência", "viagem" (RN-1140).
///
/// O fato carrega a meta inteira, e a versão mais nova pelo carimbo vale, o
/// mesmo desenho do cartão e da dívida.
@immutable
final class SavingsGoal {
  /// Cria a meta.
  const new({
    required this.id,
    required this.name,
    required this.target,
    required this.definedAt,
    this.byMonth,
    this.isClosed = false,
  });

  /// O maior nome aceito.
  static const maxName = 40;

  /// O identificador.
  final String id;

  /// O nome que a pessoa deu.
  final String name;

  /// Quanto quer juntar.
  final Money target;

  /// O mês em que quer chegar lá; nulo sem prazo.
  final BudgetMonth? byMonth;

  /// Se foi encerrada. O que já foi guardado continua registrado.
  final bool isClosed;

  /// Quando esta versão foi definida.
  final DateTime definedAt;
}
