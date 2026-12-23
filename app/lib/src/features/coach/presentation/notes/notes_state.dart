import 'package:domain/domain.dart';
import 'package:meta/meta.dart';

/// Os estados de "O que a Juju sabe". A tela faz `switch` exaustivo sobre
/// eles (ADR-002).
@immutable
sealed class NotesState {
  const new();
}

/// O livro ainda está abrindo.
final class NotesLoading extends NotesState {
  /// Cria o estado de carregamento.
  const new();
}

/// O que está anotado, separado pelo tipo.
final class NotesReady extends NotesState {
  /// Cria o estado.
  const new({
    required this.agreements,
    required this.memories,
    required this.today,
    required this.readOnly,
  });

  /// Os combinados em aberto.
  final List<CoachNote> agreements;

  /// O que ela lembra nas conversas.
  final List<CoachNote> memories;

  /// O dia de hoje.
  final LocalDate today;

  /// Consulta pela web: mostra, mas não grava (RN-906).
  final bool readOnly;

  /// Se não há nada anotado.
  bool get isEmpty => agreements.isEmpty && memories.isEmpty;
}
