import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// O que a pessoa preencheu na meta.
typedef GoalDraft = ({String name, int cents, BudgetMonth? byMonth});

/// Os estados de criar ou mudar uma meta. A tela faz `switch` exaustivo
/// sobre eles (ADR-002).
@immutable
sealed class GoalFormState {
  const new(this.draft);

  /// O que está preenchido.
  final GoalDraft draft;

  /// Sem nome ou sem valor não há meta.
  bool get canSave => draft.name.trim().isNotEmpty && draft.cents > 0;
}

/// A pessoa está preenchendo.
final class GoalFormEditing extends GoalFormState {
  /// Cria o estado de edição.
  const new(super.draft);
}

/// A meta está sendo gravada.
final class GoalFormSaving extends GoalFormState {
  /// Cria o estado de gravação.
  const new(super.draft);
}

/// Gravada. A tela fecha.
final class GoalFormSaved extends GoalFormState {
  /// Cria o estado final.
  const new(super.draft);
}
