import 'package:domain/src/balance/money_now.dart';
import 'package:domain/src/balance/month_obligations.dart';
import 'package:domain/src/balance/obligation.dart';
import 'package:domain/src/balance/obligation_kind.dart';
import 'package:domain/src/budget/finances.dart';
import 'package:domain/src/calendar/local_date.dart';
import 'package:domain/src/reminders/due_item.dart';
import 'package:domain/src/reminders/due_reminder.dart';
import 'package:domain/src/reminders/due_window.dart';
import 'package:domain/src/reminders/reminder_moment.dart';
import 'package:domain/src/reminders/reminder_target.dart';
import 'package:domain/src/reminders/reminder_words.dart';

/// Os lembretes de vencimento das próximas semanas (RN-840 a RN-849 e
/// RN-1080 a RN-1088): contas, parcelas e faturas em aberto, cada uma dois
/// dias antes e no dia, às 9h.
///
/// É função pura do livro e do dia: o app refaz a lista a cada mudança e
/// entrega ao aparelho, que só marca. Conta paga depois de publicada some
/// na próxima publicação.
abstract final class DueReminders {
  /// Quantos dias à frente a lista olha: um mês inteiro e uma semana de
  /// folga, para o app que fica dias sem abrir não perder o vencimento.
  static const horizonDays = 35;

  /// A hora em que todo lembrete chega: cedo o bastante para pagar no dia.
  static const hour = 9;

  /// Os lembretes de [finances] a partir de [today], do mais cedo ao mais
  /// tarde. Conta que a pessoa marcou como paga não lembra mais.
  static List<DueReminder> upcoming(
    Finances finances, {
    required LocalDate today,
  }) {
    final money = finances.moneyOn(today);
    return [
      for (final item in itemsWithin(
        DueWindow.from(today, days: horizonDays),
        finances,
      ))
        for (final moment in ReminderMoment.values)
          if (!_fireOn(item, moment).isBefore(today))
            _reminder(item, moment, money),
    ]..sort(_byTime);
  }

  /// O que vence em [window] e ainda não foi pago (RN-1080).
  static List<DueItem> itemsWithin(DueWindow window, Finances finances) => [
    for (final month in window.months)
      for (final item in MonthObligations.of(finances, month))
        if (item.dueOn case final due?
            when item.open.isPositive && window.contains(due))
          _item(item, due),
  ];

  static DueItem _item(Obligation item, LocalDate due) => DueItem(
    target: switch (item.kind) {
      ObligationKind.bill || ObligationKind.tithe => ReminderTarget.bills,
      ObligationKind.debt => ReminderTarget.debts,
      ObligationKind.statement => ReminderTarget.cards,
    },
    id: item.id,
    name: item.name,
    amount: item.open,
    dueOn: due,
    detail: item.detail,
  );

  static LocalDate _fireOn(DueItem item, ReminderMoment moment) =>
      item.dueOn.addDays(-moment.daysBefore);

  static DueReminder _reminder(
    DueItem item,
    ReminderMoment moment,
    MoneyNow money,
  ) => DueReminder(
    id: '${item.eventKey}:${moment.daysBefore}',
    eventKey: item.eventKey,
    fireOn: _fireOn(item, moment),
    hour: hour,
    dueOn: item.dueOn,
    title: ReminderWords.title(item, moment),
    text: ReminderWords.text(item, money),
    publicTitle: ReminderWords.publicTitle(item, moment),
    publicText: ReminderWords.publicText,
    target: item.target,
    // Saldo que não cobre: um aviso por vencimento, nunca dois (RN-846).
    oncePerEvent: !ReminderWords.covers(money, item),
  );

  static int _byTime(DueReminder a, DueReminder b) {
    final byDay = a.fireOn.compareTo(b.fireOn);
    return byDay != 0 ? byDay : a.id.compareTo(b.id);
  }
}
