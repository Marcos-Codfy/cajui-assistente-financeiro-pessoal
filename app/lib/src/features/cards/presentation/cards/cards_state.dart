import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

/// Um cartão na carteira: o plástico, a fatura a pagar e a próxima.
typedef CardLine = ({
  CreditCard card,
  CardMonthUsage? usage,
  bool hasLimit,
  Money toPay,
  Money next,
  String statementText,
  String usageText,
  CardAlert? alert,
});

/// O aviso de limite de um cartão: o fato e, quando ajuda, o detalhe.
typedef CardAlert = ({String what, String? meaning});

/// O estado da carteira.
@immutable
sealed class CardsState {
  const new({required this.canRegister});

  /// Se este aparelho pode cadastrar: a consulta pela web só lê.
  final bool canRegister;
}

/// Nenhum cartão ainda.
final class CardsEmpty extends CardsState {
  /// Cria o vazio.
  const new({required super.canRegister});
}

/// Os cartões da pessoa.
final class CardsWallet extends CardsState {
  /// Cria a carteira.
  const new({
    required this.lines,
    required this.toPay,
    required this.next,
    required super.canRegister,
  });

  /// Um cartão por linha.
  final List<CardLine> lines;

  /// Quanto falta pagar das faturas que já fecharam.
  final Money toPay;

  /// Quanto já está nas próximas.
  final Money next;
}
