import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados da tela do vale. A tela faz `switch` exaustivo sobre eles:
/// estado novo sem desenho não compila (ADR-002).
@immutable
sealed class VoucherState {
  const new();
}

/// O livro ainda está abrindo.
final class VoucherLoading extends VoucherState {
  /// Cria o estado de carregamento.
  const new();
}

/// O saldo do vale e a conferência com a operadora, com as frases prontas.
final class VoucherReady extends VoucherState {
  /// Cria o estado do vale no mês [month].
  const new({
    required this.month,
    required this.balance,
    required this.balanceCaption,
    required this.monthVoucher,
    required this.coveredCaption,
    required this.canCheck,
    required this.canSettle,
    required this.adjustments,
    this.saving = false,
    this.settled,
  });

  /// O mês do orçamento.
  final BudgetMonth month;

  /// O saldo que o Cajui calcula: o que entrou de vale menos o que foi pago
  /// com ele. É também de onde o campo da operadora parte.
  final Money balance;

  /// O que o saldo quer dizer, sem afirmar o que o livro não sabe.
  final String balanceCaption;

  /// O vale alimentação do mês.
  final Money monthVoucher;

  /// Quanto do mercado o vale cobre neste mês.
  final String coveredCaption;

  /// Se a conferência aparece: na consulta pela web o vale só se lê.
  final bool canCheck;

  /// Se o número do campo dá um acerto — inclusive para zerar (RN-123).
  final bool canSettle;

  /// Os últimos acertos, do mais novo ao mais antigo.
  final List<VoucherAdjustment> adjustments;

  /// Se o acerto está sendo gravado.
  final bool saving;

  /// O saldo que acabou de ser acertado, para o aviso; `null` sem aviso.
  final Money? settled;
}
