import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Um movimento do dinheiro de verdade: positivo entrou na conta, negativo
/// saiu dela (RN-1130).
///
/// Compra no crédito e conta ainda não paga não são movimento: o dinheiro
/// continua na conta até a fatura ou a conta serem pagas.
@immutable
final class CashMovement {
  /// Cria o movimento [id], de [amount], no dia [on].
  const new({required this.id, required this.on, required this.amount});

  /// O identificador, único entre lançamentos, rendas, faturas e metas.
  final String id;

  /// O dia em que o dinheiro se moveu.
  final LocalDate on;

  /// Quanto, com sinal.
  final Money amount;
}
