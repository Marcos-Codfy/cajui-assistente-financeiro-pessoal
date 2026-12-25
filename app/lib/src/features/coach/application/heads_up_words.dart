import 'package:cajui/src/core/format/date_labels.dart';
import 'package:domain/domain.dart';

/// As frases dos avisos da Juju (RN-1208): o fato e o que ele muda hoje.
abstract final class HeadsUpWords {
  /// O que aconteceu.
  static String what(HeadsUp headsUp, LocalDate today) {
    final name = headsUp.name;
    final amount = headsUp.amount;
    final days = headsUp.on == null ? 0 : today.daysUntil(headsUp.on!);
    final when = days == 0 ? 'hoje' : 'amanhã';
    return switch (headsUp.kind) {
      HeadsUpKind.billDue when days < 0 =>
        '$name venceu em ${DateLabels.long(headsUp.on!)}: '
            '${MoneyFormat.brl(amount!)}.',
      HeadsUpKind.billDue => '$name vence $when: ${MoneyFormat.brl(amount!)}.',
      HeadsUpKind.cardCloses => 'A fatura de $name fecha $when.',
      HeadsUpKind.billRose =>
        '$name veio ${MoneyFormat.brl(amount!)} a mais que no mês passado.',
    };
  }

  /// O que isso muda hoje.
  static String meaning(HeadsUp headsUp, LocalDate today) =>
      switch (headsUp.kind) {
        HeadsUpKind.billDue => 'Se já pagou, é só marcar.',
        HeadsUpKind.cardCloses when headsUp.on == today =>
          'Compra de hoje em diante já cai na próxima fatura.',
        HeadsUpKind.cardCloses =>
          'Compra de amanhã em diante já cai na próxima.',
        HeadsUpKind.billRose => 'Vale conferir o que mudou.',
      };

  /// O botão que resolve.
  static String action(HeadsUp headsUp) => switch (headsUp.kind) {
    HeadsUpKind.billDue => 'Ver as contas',
    HeadsUpKind.cardCloses => 'Ver a fatura',
    HeadsUpKind.billRose => 'Ver o relatório',
  };
}
