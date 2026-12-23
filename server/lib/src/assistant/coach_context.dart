import 'package:domain/domain.dart';
import 'package:server/src/assistant/amount_check.dart';

/// O que a Juju precisa saber para acompanhar, e não só responder: metas,
/// combinados, lembranças, o ritmo do mês e a próxima atitude.
///
/// Vai pronto com a pergunta, em vez de virar ferramenta: cada ferramenta é
/// uma ida e volta à IA, e quem fala não espera duas.
abstract final class CoachContext {
  /// O que a pessoa e a Juju acompanham. Os nomes da casa saem mascarados
  /// (RN-732), porque meta e anotação são texto livre.
  static Map<String, Object?> tracked(
    Finances finances,
    LocalDate today, {
    List<String> householdNames = const [],
  }) {
    String clean(String text) =>
        PiiRedactor.redact(text, householdNames: householdNames);
    final notes = finances.money.openNotes;
    return {
      'metas': [
        for (final progress in finances.money.openGoals)
          _goal(progress, today, clean),
      ],
      'combinados': [
        for (final note in notes)
          if (note.kind == CoachNoteKind.agreement)
            {
              'id': note.id,
              'texto': clean(note.text),
              'conferir_em': '${note.reviewOn}',
              if (note.isDueOn(today)) 'hora_de_conferir': true,
            },
      ],
      'lembrancas': [
        for (final note in notes)
          if (note.kind == CoachNoteKind.memory)
            {'id': note.id, 'texto': clean(note.text)},
      ],
    };
  }

  /// Os valores ditos nas anotações de [catalog]: "no máximo R\$ 100 em
  /// delivery" é da pessoa, e a Juju precisa poder repetir.
  static Set<int> amountsIn(Map<String, Object?> catalog) => {
    for (final list in [catalog['combinados'], catalog['lembrancas']])
      if (list is List)
        for (final note in list)
          if (note is Map) ...AmountCheck.writtenIn('${note['texto']}'),
  };

  /// O ritmo e a próxima atitude em [today].
  static Map<String, Object?> now(
    Finances finances,
    LocalDate today, {
    List<String> householdNames = const [],
  }) {
    final step = NextStep.of(finances, today);
    final pace = MonthPace.of(finances, today);
    return {
      'proxima_atitude': {
        'o_que': _steps[step.kind],
        if (step.name case final name?)
          'de_que': PiiRedactor.redact(name, householdNames: householdNames),
        if (step.amount case final amount?) 'valor': MoneyFormat.brl(amount),
        if (step.on case final on?) 'data': '$on',
      },
      if (pace != null)
        'ritmo_do_mes': {
          'dia_a_dia_por_dia': MoneyFormat.brl(pace.perDay),
          'dias_que_faltam': pace.daysLeft,
          'mes_termina_com_estimativa': MoneyFormat.brl(pace.endsWith),
        },
    };
  }

  static Map<String, Object?> _goal(
    GoalProgress progress,
    LocalDate today,
    String Function(String) clean,
  ) {
    final monthly = progress.perMonth(today.budgetMonth);
    return {
      'id': progress.goal.id,
      'nome': clean(progress.goal.name),
      'alvo': MoneyFormat.brl(progress.goal.target),
      'guardado': MoneyFormat.brl(progress.saved),
      'falta': MoneyFormat.brl(progress.missing),
      'percentual': progress.percent,
      if (progress.goal.byMonth case final by?) 'ate': '$by',
      if (monthly != null) 'guardar_por_mes': MoneyFormat.brl(monthly),
    };
  }

  static const Map<NextStepKind, String> _steps = {
    NextStepKind.payLate: 'pagar a conta vencida',
    NextStepKind.confirmPayment:
        'confirmar se a conta já foi paga: há um lançamento parecido',
    NextStepKind.coverShortfall: 'resolver o que falta para as contas do mês',
    NextStepKind.informBalance: 'contar quanto há no banco agora',
    NextStepKind.reviewAgreement: 'conferir o combinado',
    NextStepKind.payNext: 'separar a conta que vence logo',
    NextStepKind.watchCategory: 'olhar a categoria que mais subiu',
    NextStepKind.saveForGoal: 'guardar para a meta',
    NextStepKind.carryOn: 'nada pede atenção',
  };
}
