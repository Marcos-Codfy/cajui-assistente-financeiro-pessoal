import 'package:cajui/src/core/format/date_labels.dart';
import 'package:domain/domain.dart';

/// As frases do saldo real, as mesmas no Painel, em Meu dinheiro e no
/// widget: o mesmo número nunca aparece com dois nomes.
abstract final class BalanceWords {
  /// O nome do saldo.
  static const balance = 'Saldo';

  /// O nome dele quando saiu mais do que havia.
  static const negativeBalance = 'Saldo negativo';

  /// O que entrou e saiu no mês, embaixo do saldo.
  static String flowOf(MonthRecord record) =>
      'Entrou ${MoneyFormat.brl(record.cameIn)} · '
      'saiu ${MoneyFormat.brl(record.wentOut)}';

  /// De onde vem o saldo do Painel. Com o saldo do banco informado, ele parte
  /// daquele número: mostrar só o que entrou e saiu daria uma conta que não
  /// fecha.
  static String originOf(MoneyNow money, MonthRecord record) =>
      money.balance.isInformed
      ? 'A partir do saldo que você informou em '
            '${DateLabels.long(money.balance.since)}.'
      : flowOf(record);

  /// Quanto do que entrou já foi gasto.
  static String spentShareOf(MonthRecord record) => switch (record.spentShare) {
    final share? => '${(share * 100).round()}% do que entrou',
    null => 'Nada entrou neste mês ainda.',
  };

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
