import 'package:domain/src/balance/month_obligations.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/card/credit_card.dart';
import 'package:domain/src/card/statement_cycle.dart';
import 'package:domain/src/coach/category_change.dart';
import 'package:domain/src/coach/heads_up_kind.dart';
import 'package:domain/src/money/money.dart';
import 'package:meta/meta.dart';

/// Um aviso com iniciativa (RN-1208): algo que muda o que a pessoa faria
/// hoje. Sai do livro, sem IA: não custa nada e não inventa.
@immutable
final class HeadsUp {
  /// Cria o aviso.
  const new(
    this.kind, {
    required this.id,
    required this.name,
    this.amount,
    this.on,
    this.others = const [],
  });

  /// Os avisos de [today] em [finances], do mais urgente para o menos, no
  /// máximo [most]. Os de [dismissed] saem antes da conta: um aviso já
  /// dispensado não pode tomar o lugar do próximo.
  static List<HeadsUp> of(
    Finances finances, {
    required Iterable<CreditCard> cards,
    required LocalDate today,
    Iterable<String> dismissed = const [],
  }) {
    bool isNew(HeadsUp each) => !dismissed.contains(each.key);
    return [
      ?_together(_due(finances, today).where(isNew).toList()),
      ..._closing(cards, today).where(isNew),
      ..._risen(finances, today).where(isNew),
    ].take(most).toList();
  }

  /// As contas a vencer num aviso só: duas iguais, com o mesmo botão, tomavam
  /// a tela inteira para dizer a mesma coisa.
  static HeadsUp? _together(List<HeadsUp> due) => switch (due) {
    [] => null,
    [final only] => only,
    [final first, ...final others] => HeadsUp(
      first.kind,
      id: first.id,
      name: first.name,
      on: first.on,
      amount: due.fold<Money>(Money.zero, (sum, each) => sum + each.amount!),
      others: others,
    ),
  };

  /// Mais que isto vira lista, e lista ninguém lê.
  static const most = 2;

  /// O que aconteceu.
  final HeadsUpKind kind;

  /// O cartão ou a conta.
  final String id;

  /// O nome dela.
  final String name;

  /// Quanto falta pagar, ou quanto subiu.
  final Money? amount;

  /// Quando vence ou fecha.
  final LocalDate? on;

  /// As outras contas do mesmo aviso.
  final List<HeadsUp> others;

  /// O que se guarda ao dispensar: cada conta tem a sua, e pagar uma não faz
  /// o aviso das outras voltar.
  Iterable<String> get keys => [key, for (final each in others) each.key];

  /// A identidade do aviso: dispensado, este não volta; o do mês que vem, sim.
  String get key => '${kind.name}:$id:${on ?? ''}';

  static Iterable<HeadsUp> _due(Finances finances, LocalDate today) => [
    for (final item in finances.moneyOn(today).open)
      if (item.dueOn case final due? when today.daysUntil(due) <= 1)
        HeadsUp(
          HeadsUpKind.billDue,
          id: item.id,
          name: item.name,
          amount: item.open,
          on: due,
        ),
  ];

  static Iterable<HeadsUp> _closing(
    Iterable<CreditCard> cards,
    LocalDate today,
  ) => [
    for (final card in cards)
      if (_closesOn(card, today) case final closes
          when today.daysUntil(closes) <= 1)
        HeadsUp(
          HeadsUpKind.cardCloses,
          id: card.id,
          name: card.name,
          on: closes,
        ),
  ];

  /// No dia do fechamento, a compra já cai na fatura seguinte (RN-303): o
  /// ciclo de hoje é o que começou agora, e a que fechou é a de antes.
  static LocalDate _closesOn(CreditCard card, LocalDate today) {
    final cycle = StatementCycle.containing(card, today);
    return cycle.startsOn == today ? today : cycle.closesOn;
  }

  /// As contas do mês pagas agora e no mês passado, com a régua do relatório
  /// (RN-834) para o que é mudança de verdade.
  static Iterable<HeadsUp> _risen(Finances finances, LocalDate today) {
    final month = today.budgetMonth;
    final before = {
      for (final item in MonthObligations.of(finances, month.previous))
        if (_isPaidBill(item)) item.id: item.paidAmount,
    };
    return [
      for (final item in MonthObligations.of(finances, month))
        if (before[item.id] case final paid? when _isPaidBill(item))
          if (CategoryChange(
                categoryId: item.id,
                name: item.name,
                amount: item.paidAmount,
                before: paid,
              )
              case final change when change.rose)
            HeadsUp(
              HeadsUpKind.billRose,
              id: item.id,
              name: item.name,
              amount: change.difference,
              on: month.firstDay,
            ),
    ];
  }

  /// Fatura muda todo mês por natureza, e o relatório já fala dela.
  static bool _isPaidBill(Obligation item) =>
      item.isPaid && item.kind == ObligationKind.bill;
}
