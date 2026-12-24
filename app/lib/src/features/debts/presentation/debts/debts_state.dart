import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

/// O estado da tela de dívidas.
@immutable
sealed class DebtsState {
  const new({required this.canRegister});

  /// Se este aparelho pode cadastrar: a consulta pela web só lê.
  final bool canRegister;
}

/// Nada a acompanhar: nem dívida, nem parcela de cartão.
final class DebtsEmpty extends DebtsState {
  /// Cria o vazio.
  const new({required super.canRegister});
}

/// Há o que acompanhar.
final class DebtsListed extends DebtsState {
  /// Cria a lista.
  const new({
    required this.overview,
    required this.today,
    required super.canRegister,
  });

  /// As dívidas e as parcelas de cartão, já separadas (RN-1035).
  final DebtsOverview overview;

  /// O dia de hoje, para dizer o que ainda vence.
  final LocalDate today;
}
