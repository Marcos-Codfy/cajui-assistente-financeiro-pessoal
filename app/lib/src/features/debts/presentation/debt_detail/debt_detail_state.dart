import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados do detalhe de uma dívida. A tela faz `switch` exaustivo sobre
/// eles (ADR-002).
@immutable
sealed class DebtDetailState {
  const new();
}

/// O livro ainda está abrindo.
final class DebtDetailLoading extends DebtDetailState {
  /// Cria o estado de carregamento.
  const new();
}

/// A dívida foi apagada: não há mais o que mostrar, e a tela já está
/// fechando.
final class DebtDetailGone extends DebtDetailState {
  /// Cria o estado de dívida que não existe mais.
  const new();
}

/// A dívida como está hoje, pronta para desenhar.
final class DebtDetailReady extends DebtDetailState {
  /// Cria o estado com o que o domínio calculou.
  const new({
    required this.debt,
    required this.owed,
    required this.today,
    required this.caption,
    required this.canEdit,
    required this.isFirst,
    this.meter,
  });

  /// A dívida como está hoje: na parcelada, o calendário já venceu parcelas
  /// que o cadastro não contava (RN-1030).
  final Debt debt;

  /// O saldo nominal — a soma das parcelas que faltam (RN-510).
  final Money owed;

  /// O dia de hoje, para a seção de quitar antes.
  final LocalDate today;

  /// A frase sob o saldo: quitada, sem parcela, ou quando quita no ritmo.
  final String caption;

  /// O medidor de quanto já foi pago, de 0 a 1 (RN-541); `null` quando a
  /// dívida não tem começo e fim para medir.
  final double? meter;

  /// Se dá para mexer na dívida: a consulta pela web não grava.
  final bool canEdit;

  /// Se ela já é a primeira da fila de quitação — ou a fila está vazia.
  final bool isFirst;
}
