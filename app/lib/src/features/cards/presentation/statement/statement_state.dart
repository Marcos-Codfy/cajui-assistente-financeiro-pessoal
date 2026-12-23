import 'package:cajui/src/features/cards/application/statement_view.dart';
import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

/// Uma fatura na tela: o cálculo dela, o que tem dentro e a conta a pagar.
typedef StatementPart = ({
  StatementView view,
  CardStatementOutlook outlook,
  Obligation? bill,
});

/// O estado da tela da fatura.
@immutable
sealed class StatementState {
  const new();
}

/// O registro ainda está abrindo: a tela já diz de que cartão é.
final class StatementLoading extends StatementState {
  /// Cria a espera de [title].
  const new(this.title);

  /// O nome do cartão.
  final String title;
}

/// As faturas à vista.
final class StatementReady extends StatementState {
  /// Cria o estado.
  const new({
    required this.card,
    required this.limit,
    required this.closed,
    required this.next,
    required this.ahead,
    required this.canEdit,
  });

  /// O cartão, como está agora.
  final CreditCard card;

  /// O uso do limite; nulo quando a pessoa não informou limite.
  final CardLimitUsage? limit;

  /// A fatura que já fechou.
  final StatementPart closed;

  /// A que ainda recebe compras.
  final StatementPart next;

  /// O que já está comprometido nas próximas faturas.
  final List<CardCommitment> ahead;

  /// Se este aparelho pode mudar o cartão: a consulta pela web só lê.
  final bool canEdit;

  /// Se o cartão ainda não tem nada para mostrar.
  bool get nothingYet => closed.bill == null && next.outlook.isEmpty;

  /// Se há parcela ou conta fixa nas próximas faturas.
  bool get hasCommitment => ahead.any((month) => month.total.isPositive);
}
