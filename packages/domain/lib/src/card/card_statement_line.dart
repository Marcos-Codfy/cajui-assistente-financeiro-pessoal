import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Uma linha da fatura: a compra feita nela ou a parcela cobrada nela
/// (RN-331).
@immutable
final class CardStatementLine {
  /// Uma compra à vista, feita em [on].
  const new purchase({
    required this.name,
    required this.amount,
    required LocalDate this.on,
    required String this.categoryId,
    required String this.entryId,
  }) : number = null,
       total = null,
       debtId = null;

  /// A parcela [number] de [total]. Vem de uma compra lançada ([entryId]) ou
  /// de uma que começou antes do app ([debtId], RN-351).
  const new installment({
    required this.name,
    required this.amount,
    required int this.number,
    required int this.total,
    this.entryId,
    this.debtId,
  }) : on = null,
       categoryId = null;

  /// O que foi comprado.
  final String name;

  /// Quanto entra nesta fatura.
  final Money amount;

  /// O dia da compra; nulo na parcela.
  final LocalDate? on;

  /// A categoria da compra; nula na parcela, que conta como dívida.
  final String? categoryId;

  /// O lançamento de origem.
  final String? entryId;

  /// A parcela em andamento de origem.
  final String? debtId;

  /// O número da parcela.
  final int? number;

  /// Quantas parcelas há ao todo.
  final int? total;

  /// Se é uma parcela.
  bool get isInstallment => number != null;
}
