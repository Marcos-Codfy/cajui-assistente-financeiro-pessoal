import 'package:cajui/src/core/format/date_labels.dart';
import 'package:domain/domain.dart';

/// As frases do acompanhamento: a próxima atitude, as metas e o relatório.
/// Diz o fato e o que dá para fazer, sem julgar.
abstract final class CoachWords {
  static String _brl(Money amount) => MoneyFormat.brl(amount);

  /// O que fazer agora, em uma frase; nulo quando nada pede atenção.
  static String? stepTitle(NextStep step) => switch (step.kind) {
    NextStepKind.payLate => 'Pagar ${step.name}, ${_brl(step.amount!)}.',
    NextStepKind.confirmPayment => '${step.name} já foi paga?',
    NextStepKind.coverShortfall =>
      'Faltam ${_brl(step.amount!)} para as contas do mês.',
    NextStepKind.informBalance => 'Informar o saldo do banco.',
    NextStepKind.reviewAgreement => 'Conferir o combinado: ${step.name}.',
    NextStepKind.payNext => 'Separar ${_brl(step.amount!)} para ${step.name}.',
    NextStepKind.watchCategory => 'Olhar ${step.name}.',
    NextStepKind.saveForGoal =>
      'Guardar ${_brl(step.amount!)} para ${step.name}.',
    NextStepKind.carryOn => null,
  };

  /// Se [step] vira aviso. A conta a pagar já aparece logo abaixo do saldo,
  /// com o "Paguei": o aviso diria o mesmo duas vezes.
  static bool hasNotice(NextStep step) => switch (step.kind) {
    NextStepKind.payLate ||
    NextStepKind.payNext ||
    NextStepKind.carryOn => false,
    _ => true,
  };

  /// Por que é essa a próxima atitude.
  static String stepReason(NextStep step) => switch (step.kind) {
    NextStepKind.payLate =>
      step.on == null
          ? 'Esta conta já venceu.'
          : _closing('Venceu em ', step.on!),
    NextStepKind.confirmPayment =>
      'Há um lançamento de valor parecido. Se for ela, toque em "Paguei" e '
          'confirme: nada é descontado de novo.',
    NextStepKind.coverShortfall =>
      'O saldo e o salário esperado não cobrem o que está em aberto.',
    NextStepKind.informBalance =>
      'Com ele, os números daqui ficam iguais aos da sua conta.',
    NextStepKind.reviewAgreement => 'Chegou o dia de ver se deu certo.',
    NextStepKind.payNext =>
      step.on == null ? 'É a próxima conta.' : _closing('Vence em ', step.on!),
    NextStepKind.watchCategory =>
      'Subiu ${_brl(step.amount!)} em relação aos mesmos dias do mês '
          'passado.',
    NextStepKind.saveForGoal => 'É o valor do mês para chegar no prazo.',
    NextStepKind.carryOn => '',
  };

  /// O dia no fim da frase. "15 de out." já termina em ponto; mês de nome
  /// curto, como maio, não.
  static String _closing(String text, LocalDate on) {
    final sentence = '$text${DateLabels.dayMonth(on)}';
    return sentence.endsWith('.') ? sentence : '$sentence.';
  }

  /// O rótulo do botão que leva à próxima atitude.
  static String stepAction(NextStep step) => switch (step.kind) {
    NextStepKind.payLate ||
    NextStepKind.confirmPayment ||
    NextStepKind.payNext ||
    NextStepKind.coverShortfall => 'Ver as contas',
    NextStepKind.informBalance => 'Informar o saldo',
    NextStepKind.reviewAgreement => 'Conferir',
    NextStepKind.watchCategory => 'Ver o relatório',
    NextStepKind.saveForGoal || NextStepKind.carryOn => 'Ver as metas',
  };

  /// Quanto falta para a meta e o que guardar por mês.
  static String goalCaption(GoalProgress progress, BudgetMonth current) {
    final target = 'de ${_brl(progress.goal.target)}';
    if (progress.isReached) return '$target · meta alcançada';
    final missing = '$target · faltam ${_brl(progress.missing)}';
    final monthly = progress.perMonth(current);
    final by = progress.goal.byMonth;
    if (monthly == null || by == null) return missing;
    if (by.isBefore(current)) return '$missing · o prazo passou';
    return '$missing · ${_brl(monthly)} por mês até ${DateLabels.month(by)}';
  }

  /// Como [now] se compara com [before].
  static String versus(Money now, Money before, {required bool isMonth}) {
    final when = isMonth
        ? 'nos mesmos dias do mês passado'
        : 'nos sete dias anteriores';
    if (!before.isPositive) return 'Sem gastos $when para comparar.';
    final gap = now - before;
    if (gap.isZero) return 'O mesmo que $when.';
    final how = gap.isPositive
        ? '${_brl(gap)} a mais'
        : '${_brl(-gap)} a menos';
    return '$how que $when.';
  }

  /// O que mudou numa categoria.
  static String change(CategoryChange change) => change.before.isPositive
      ? 'Antes: ${_brl(change.before)}'
      : 'Sem gasto no período anterior';

  /// O ritmo do mês, dito como estimativa. "Na conta" porque a frase fica
  /// embaixo do total gasto, e sem isso lia-se como previsão de gasto.
  static String pace(MonthPace pace) => pace.endsWith.isNegative
      ? 'Nesse ritmo, faltariam ${_brl(-pace.endsWith)} no fim do mês.'
      : 'Nesse ritmo, você fecha com ${_brl(pace.endsWith)} na conta no fim '
            'do mês.';

  /// Os dias sem lançamento, que podem ser só dias sem gasto.
  static String silent(int days) => days == 1
      ? '1 dia sem nenhum lançamento. Se faltou algo, dá tempo de lançar.'
      : '$days dias sem nenhum lançamento. Se faltou algo, dá tempo de '
            'lançar.';
}
