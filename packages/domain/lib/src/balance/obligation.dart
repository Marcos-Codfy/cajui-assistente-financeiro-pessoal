import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/calendar/budget_month.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Um compromisso do mês: a conta, a parcela, a fatura ou o dízimo, pago ou
/// a pagar (RN-1134).
///
/// Estar aqui não tira nada do saldo. O saldo muda quando a pessoa paga.
@immutable
final class Obligation {
  /// Cria o compromisso.
  const new({
    required this.kind,
    required this.id,
    required this.name,
    required this.amount,
    required this.month,
    this.dueOn,
    this.paidAmount = Money.zero,
    this.isPaid = false,
    this.likelyEntryId,
    this.detail,
  });

  /// De onde ele vem.
  final ObligationKind kind;

  /// O identificador da conta, da dívida ou do cartão.
  final String id;

  /// Como a pessoa chama: "Aluguel".
  final String name;

  /// O valor esperado; na fatura, o total dela.
  final Money amount;

  /// O mês do compromisso.
  final BudgetMonth month;

  /// O dia em que vence; nulo na conta sem dia.
  final LocalDate? dueOn;

  /// Quanto já foi pago.
  final Money paidAmount;

  /// Se já está resolvido. Conta paga com valor menor que o previsto está
  /// paga: a luz que veio mais barata não deixa resto.
  final bool isPaid;

  /// Um lançamento que parece ser este pagamento, para a pessoa confirmar
  /// em vez de lançar de novo (RN-1135).
  final String? likelyEntryId;

  /// O que ajuda a reconhecer: "Parcela 6 de 10". Nulo quando não há.
  final String? detail;

  /// A chave única dentro da lista.
  String get key => '${kind.name}:$id:$month';

  /// Quanto ainda falta pagar. Fatura paga em parte deixa o resto.
  Money get open =>
      isPaid ? Money.zero : (amount - paidAmount).orZeroIfNegative;

  /// Se passou do vencimento em [today] sem pagamento.
  bool isLateOn(LocalDate today) {
    final due = dueOn;
    return !isPaid && due != null && today.isAfter(due);
  }
}
