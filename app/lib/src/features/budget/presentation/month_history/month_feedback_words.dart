import 'package:cajui/src/core/appearance/flow_look.dart';
import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/budget/presentation/month_history/month_history_state.dart';
import 'package:domain/domain.dart';

/// O que o "Mês a mês" diz de cada mês, em palavras.
abstract final class MonthFeedbackWords {
  /// "novembro", sem o ano.
  static String nameOf(BudgetMonth month) =>
      DateLabels.month(month).split(' ').first;

  /// A frase principal: melhor ou pior que o mês anterior.
  static String headline(MonthHistoryReady state) {
    final change = state.selected.balanceChange;
    final before = nameOf(state.selected.record.month.previous);
    if (state.isRunning) {
      return state.toPay.isPositive
          ? 'O mês está correndo. Ainda falta pagar ${_brl(state.toPay)}.'
          : 'O mês está correndo, e as contas estão pagas.';
    }
    return switch (change) {
      null => 'É o primeiro mês registrado.',
      Money(isZero: true) => 'Fechou igual a $before.',
      Money(isNegative: true) => '${_brl(-change)} abaixo de $before.',
      _ => '${_brl(change)} acima de $before.',
    };
  }

  /// O que puxou a mudança; nulo quando nada mudou.
  static String? reason(MonthFeedback feedback) {
    final parts = [
      if (feedback.biggestRise case (:final group, :final difference))
        '${FlowLook.nameOf(group)}: ${_brl(difference)} a mais',
      if (feedback.biggestFall case (:final group, :final difference))
        '${FlowLook.nameOf(group)}: ${_brl(-difference)} a menos',
    ];
    return parts.isEmpty ? null : '${parts.join('. ')}.';
  }

  /// A sequência de meses no positivo.
  static String streak(int months) => switch (months) {
    0 => 'Nenhum mês seguido no positivo ainda',
    1 => '1 mês no positivo',
    _ => '$months meses seguidos no positivo',
  };

  /// Quanto falta para a meta.
  static String goal(int months) {
    final left = MonthHistoryReady.goal - months;
    return switch (left) {
      <= 0 => 'A meta de três meses está de pé.',
      1 => 'Falta 1 mês para a meta de três seguidos.',
      _ => 'Faltam $left meses para a meta de três seguidos.',
    };
  }

  static String _brl(Money amount) => MoneyFormat.brl(amount);
}
