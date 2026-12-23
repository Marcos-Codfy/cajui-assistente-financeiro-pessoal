import 'package:cajui/src/core/format/date_labels.dart';
import 'package:domain/domain.dart';

/// As frases do saldo real, as mesmas no Painel, em Meu dinheiro e no
/// widget: o mesmo número nunca aparece com dois nomes.
abstract final class BalanceWords {
  /// O nome do saldo.
  static const balance = 'Meu saldo';

  /// O que o saldo inclui.
  static String balanceCaption(MoneyNow money) => money.balance.isInformed
      ? 'O que há na conta hoje. Conta só sai daqui quando você paga.'
      : 'Só o que entrou menos o que saiu neste mês. Informe o saldo do '
            'banco para o número ficar certo.';

  /// O que falta pagar, em palavras.
  static String toPayCaption(MoneyNow money) {
    final count = money.open.length;
    if (count == 0) {
      return money.paid.isEmpty
          ? 'Nenhuma conta cadastrada para este mês.'
          : 'Tudo pago neste mês.';
    }
    final late = money.late.length;
    final bills = count == 1 ? '1 conta em aberto' : '$count contas em aberto';
    return switch (late) {
      0 => bills,
      1 => '$bills · 1 venceu',
      _ => '$bills · $late venceram',
    };
  }

  /// O nome do que fica depois de pagar tudo.
  static String afterBillsLabel(MoneyNow money) => money.afterBills.isNegative
      ? 'Faltam para pagar tudo'
      : 'Depois de pagar tudo';

  /// O salário que ainda deve cair e o que ele muda.
  static String afterBillsCaption(MoneyNow money) {
    final expected = money.expectedIncome;
    if (!expected.isPositive) {
      return money.afterBills.isNegative
          ? 'O saldo de hoje não cobre as contas em aberto.'
          : 'É o que fica se você pagar as contas em aberto hoje.';
    }
    return 'Ainda deve entrar ${MoneyFormat.brl(expected)} de salário, que só '
        'conta quando cair.';
  }

  /// Quando [item] vence e como está, em palavras.
  static String whenOf(Obligation item, LocalDate today) {
    final due = item.dueOn;
    final detail = item.detail;
    final when = switch (due) {
      null => 'sem dia marcado',
      _ when item.isPaid => 'paga',
      _ when due == today => 'vence hoje',
      _ when item.isLateOn(today) => 'venceu ${_day(due, today)}',
      _ => 'vence ${_day(due, today)}',
    };
    return detail == null ? when : '$detail · $when';
  }

  static String _day(LocalDate day, LocalDate today) =>
      day.budgetMonth == today.budgetMonth
      ? 'dia ${day.day}'
      : DateLabels.dayMonth(day);
}
