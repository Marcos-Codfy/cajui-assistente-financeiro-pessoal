import 'package:domain/src/balance/money_now.dart';
import 'package:domain/src/calendar/calendar_words.dart';
import 'package:domain/src/money/money_format.dart';
import 'package:domain/src/reminders/due_item.dart';
import 'package:domain/src/reminders/reminder_moment.dart';
import 'package:domain/src/reminders/reminder_target.dart';

/// As frases dos lembretes de vencimento (RN-1085), no tom do guia de voz:
/// fato, valor e como fica o saldo — nunca "pague já", nunca alarme.
///
/// O saldo é o real (RN-1130). Sem o saldo do banco informado, a frase não
/// fala dele: seria um número que a pessoa não reconhece.
abstract final class ReminderWords {
  /// O que aparece na tela bloqueada no lugar do texto (RN-843).
  static const publicText = 'Desbloqueie para ver o valor.';

  /// "Aluguel vence sábado, 10", "Carnê da loja: parcela vence hoje".
  static String title(DueItem item, ReminderMoment moment) =>
      '${_subject(item)} vence ${_when(item, moment)}';

  /// O título da tela bloqueada, sem nome e sem valor: "Uma conta vence
  /// sábado, 10".
  static String publicTitle(DueItem item, ReminderMoment moment) =>
      '${_kind(item.target)} vence ${_when(item, moment)}';

  /// O valor, como fica o saldo e, se ele não cobre, onde rever (RN-842).
  static String text(DueItem item, MoneyNow money) => [
    _amount(item),
    ?_effect(item, money),
    if (!covers(money, item)) _whereToLook(item.target),
  ].join(' ');

  /// Se o saldo paga [item]. Sem saldo informado, não há como dizer que não.
  static bool covers(MoneyNow money, DueItem item) =>
      !money.balance.isInformed || money.balance.amount >= item.amount;

  static String _subject(DueItem item) => switch (item.target) {
    ReminderTarget.bills => item.name,
    ReminderTarget.debts => '${item.name}: parcela',
    ReminderTarget.cards => item.name,
  };

  static String _kind(ReminderTarget target) => switch (target) {
    ReminderTarget.bills => 'Uma conta',
    ReminderTarget.debts => 'Uma parcela',
    ReminderTarget.cards => 'Uma fatura',
  };

  static String _when(DueItem item, ReminderMoment moment) =>
      moment == ReminderMoment.onTheDay
      ? 'hoje'
      : '${CalendarWords.weekday(item.dueOn)}, ${item.dueOn.day}';

  static String _amount(DueItem item) {
    final amount = MoneyFormat.brl(item.amount);
    final detail = item.detail;
    return detail == null ? '$amount.' : '$detail, $amount.';
  }

  static String? _effect(DueItem item, MoneyNow money) {
    if (!money.balance.isInformed) return null;
    final left = money.balance.amount - item.amount;
    return left.isNegative
        ? 'Faltam ${MoneyFormat.brl(-left)} no saldo para pagar.'
        : 'Depois de pagar, seu saldo fica em ${MoneyFormat.brl(left)}.';
  }

  /// Os ajustes moram em Minhas contas; o que negociar, nas dívidas.
  static String _whereToLook(ReminderTarget target) =>
      target == ReminderTarget.debts
      ? 'Dá para rever em Minhas dívidas.'
      : 'Dá para rever em Minhas contas.';
}
