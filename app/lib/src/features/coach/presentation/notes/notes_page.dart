import 'dart:async';

import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/features/coach/presentation/notes/notes_state.dart';
import 'package:cajui/src/features/coach/presentation/notes/notes_view_model.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que a Juju sabe da pessoa (RN-1150): os combinados e o que ela lembra
/// nas conversas. Tudo o que ela anota aparece aqui, e daqui se apaga.
class NotesPage extends ConsumerWidget {
  /// Cria a tela.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notesViewModelProvider);
    return CajuiScreen(
      title: 'O que a Juju sabe',
      onBack: context.back,
      children: switch (state) {
        NotesLoading() => const [CajuiSkeleton(height: 112)],
        NotesReady(isEmpty: true) => const [
          CajuiEmptyState(
            title: 'Nada anotado ainda',
            message:
                'Quando você combinar algo com a Juju, ou pedir para ela '
                'lembrar, a anotação aparece aqui.',
          ),
        ],
        NotesReady() => _notes(
          state,
          ref.read(notesViewModelProvider.notifier),
        ),
      },
    );
  }

  static List<Widget> _notes(NotesReady state, NotesViewModel model) => [
    if (state.agreements.isNotEmpty) ...[
      const CajuiSectionTitle('Combinados'),
      for (final note in state.agreements)
        _card(
          note,
          caption: _whenOf(note, state.today),
          actions: [
            if (!state.readOnly) ...[
              _action('Cumpri', () => model.close(note, kept: true)),
              _action('Não deu', () => model.close(note, kept: false)),
              _action('Apagar', () => model.close(note)),
            ],
          ],
        ),
    ],
    if (state.memories.isNotEmpty) ...[
      const CajuiSectionTitle('Lembranças'),
      for (final note in state.memories)
        _card(
          note,
          caption: 'Ela leva isso em conta nas conversas',
          actions: [
            if (!state.readOnly) _action('Apagar', () => model.close(note)),
          ],
        ),
    ],
  ];

  static String _whenOf(CoachNote note, LocalDate today) {
    final on = note.reviewOn;
    if (on == null) return 'Sem dia marcado';
    return note.isDueOn(today)
        ? 'Hora de conferir'
        : 'Conferir em ${DateLabels.dayMonth(on)}';
  }

  static Widget _card(
    CoachNote note, {
    required String caption,
    required List<Widget> actions,
  }) => Padding(
    key: ValueKey(note.id),
    padding: const EdgeInsets.only(bottom: CajuiSpacing.md),
    child: CajuiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CajuiListRow(title: note.text, subtitle: caption),
          if (actions.isNotEmpty)
            Wrap(spacing: CajuiSpacing.sm, children: actions),
        ],
      ),
    ),
  );

  static Widget _action(String label, Future<void> Function() onTap) =>
      CajuiButton(
        label: label,
        size: CajuiButtonSize.compact,
        variant: CajuiButtonVariant.ghost,
        onPressed: () => unawaited(onTap()),
      );
}
