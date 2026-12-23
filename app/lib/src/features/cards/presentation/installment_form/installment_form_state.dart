import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:flutter/foundation.dart';

/// O estado do cadastro de uma parcela de cartão.
@immutable
sealed class InstallmentFormState {
  const new();
}

/// Preenchendo, com o aviso do que a regra recusou.
final class InstallmentFormEditing extends InstallmentFormState {
  /// Cria o preenchimento.
  const new({this.problem});

  /// O que a regra recusou; nulo sem recusa.
  final PresentedError? problem;
}

/// Gravando.
final class InstallmentFormSaving extends InstallmentFormState {
  /// Cria a espera.
  const new();
}

/// Gravada ou apagada: a tela fecha.
final class InstallmentFormSaved extends InstallmentFormState {
  /// Cria o fim.
  const new();
}
