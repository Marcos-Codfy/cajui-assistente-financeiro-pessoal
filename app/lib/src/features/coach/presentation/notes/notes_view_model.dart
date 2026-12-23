import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/coach/application/coach_service.dart';
import 'package:cajui/src/features/coach/presentation/notes/notes_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel de "O que a Juju sabe" (ADR-002).
class NotesViewModel extends Notifier<NotesState> {
  @override
  NotesState build() {
    final notes = ref.watch(financesProvider)?.money.openNotes;
    if (notes == null) return const NotesLoading();
    List<CoachNote> of(CoachNoteKind kind) => [
      for (final note in notes)
        if (note.kind == kind) note,
    ];
    return NotesReady(
      agreements: of(CoachNoteKind.agreement),
      memories: of(CoachNoteKind.memory),
      today: ref.watch(todayProvider),
      readOnly: !ref.watch(ledgerUplinkProvider).isPaired,
    );
  }

  /// Encerra [note]; [kept] diz se o combinado foi cumprido.
  Future<void> close(CoachNote note, {bool? kept}) =>
      ref.read(coachServiceProvider).closeNote(note.id, kept: kept);
}

/// O ViewModel de "O que a Juju sabe". Descartado ao fechar a tela.
final NotifierProvider<NotesViewModel, NotesState> notesViewModelProvider =
    NotifierProvider.autoDispose(NotesViewModel.new);
