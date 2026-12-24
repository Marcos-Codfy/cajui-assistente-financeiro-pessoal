import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

/// O estado da tela de uma dívida.
@immutable
sealed class DebtDetailState {
  const new();
}

/// O registro ainda está abrindo.
final class DebtDetailLoading extends DebtDetailState {
  /// Cria a espera.
  const new();
}

/// A dívida não existe mais: foi apagada, aqui ou no outro celular.
final class DebtDetailGone extends DebtDetailState {
  /// Cria a ausência.
  const new();
}

/// A dívida à vista.
final class DebtDetailReady extends DebtDetailState {
  /// Cria o estado.
  const new({
    required this.progress,
    required this.today,
    required this.caption,
    required this.canEdit,
    required this.isFirst,
    this.bill,
  });

  /// O andamento: quantas pagas, quanto falta e quando acaba.
  final DebtProgress progress;

  /// A parcela deste mês, para pagar ou desfazer; nula quando não há.
  final Obligation? bill;

  /// O dia de hoje.
  final LocalDate today;

  /// A frase embaixo do que ainda se deve.
  final String caption;

  /// Se este aparelho pode mudar a dívida: a consulta pela web só lê.
  final bool canEdit;

  /// Se já é a primeira da fila de quitação.
  final bool isFirst;

  /// A dívida.
  Debt get debt => progress.debt;

  /// Quanto ainda se deve.
  Money get owed => progress.left;
}
