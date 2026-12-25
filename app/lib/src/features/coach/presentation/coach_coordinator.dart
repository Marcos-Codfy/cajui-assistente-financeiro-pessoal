import 'package:cajui/src/core/navigation/navigation_providers.dart';
import 'package:cajui/src/core/navigation/scene_navigator.dart';
import 'package:cajui/src/features/coach/presentation/goal_form/goal_form_page.dart';
import 'package:cajui/src/features/coach/presentation/goals/goals_page.dart';
import 'package:cajui/src/features/coach/presentation/month_report/month_report_page.dart';
import 'package:cajui/src/features/coach/presentation/notes/notes_page.dart';
import 'package:cajui/src/features/coach/presentation/report/report_page.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Para onde levam as telas do acompanhamento (ADR-031).
final class CoachCoordinator {
  /// Cria o coordinator sobre o navegador de cenas.
  const new(this._navigator);

  final SceneNavigator _navigator;

  /// As metas.
  Future<void> openGoals() => _navigator.push<void>(const GoalsPage());

  /// Criar uma meta, ou mudar [goal].
  Future<void> openGoalForm([SavingsGoal? goal]) =>
      _navigator.push<void>(GoalFormPage(goal: goal));

  /// O que a Juju sabe: combinados e lembranças.
  Future<void> openNotes() => _navigator.push<void>(const NotesPage());

  /// O relatório da semana e do mês.
  Future<void> openReport() => _navigator.push<void>(const ReportPage());

  /// O relatório de [month] que a Juju montou, com a leitura dela.
  Future<void> openMonthReport(BudgetMonth month, {String? reading}) =>
      _navigator.push<void>(MonthReportPage(month: month, reading: reading));
}

/// O coordinator do acompanhamento.
final coachCoordinatorProvider = Provider<CoachCoordinator>(
  (ref) => CoachCoordinator(ref.watch(sceneNavigatorProvider)),
);
