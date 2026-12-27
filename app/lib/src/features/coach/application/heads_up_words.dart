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
      HeadsUpKind.billDue when headsUp.others.isNotEmpty => _several(
        headsUp,
        today,
      ),
      HeadsUpKind.billDue when days < 0 =>
        '$name venceu em ${DateLabels.long(headsUp.on!)}: '
            '${MoneyFormat.brl(amount!)}.',
      HeadsUpKind.billDue => '$name vence $when: ${MoneyFormat.brl(amount!)}.',
      HeadsUpKind.cardCloses => 'A fatura de $name fecha $when.',
      HeadsUpKind.billRose =>
        '$name veio ${MoneyFormat.brl(amount!)} a mais que no mês passado.',
    };
  }

  static String _several(HeadsUp headsUp, LocalDate today) {
    final all = [headsUp, ...headsUp.others];
    final isAllLate = all.every((each) => today.daysUntil(each.on!) < 0);
    final names = [for (final each in all) each.name];
    final (shown, last) = names.length <= _named
        ? (names.sublist(0, names.length - 1), names.last)
        : (names.take(_named - 1), 'mais ${names.length - _named + 1}');
    final list = '${shown.join(', ')} e $last';
    return isAllLate
        ? '${all.length} contas venceram: $list.'
        : '${all.length} contas para pagar até amanhã: $list.';
  }

  /// Nomes demais viram uma frase que ninguém lê.
  static const _named = 3;

  /// O que isso muda hoje.
  static String meaning(HeadsUp headsUp, LocalDate today) =>
      switch (headsUp.kind) {
        HeadsUpKind.billDue when headsUp.others.isNotEmpty =>
          'São ${MoneyFormat.brl(headsUp.amount!)}. Se já pagou, é só marcar.',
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
