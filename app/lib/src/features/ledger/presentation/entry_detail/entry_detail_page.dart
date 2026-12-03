import 'package:cajui/src/core/navigation/coordinator_access.dart';
import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/entry_detail_state.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/entry_detail_view_model.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/widgets/entry_detail_sections.dart';
import 'package:cajui/src/features/ledger/presentation/ledger_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Um lançamento por inteiro, e o que dá para fazer com ele: corrigir,
/// registrar que o dinheiro voltou, cancelar (RN-208 a RN-211).
///
/// Nenhuma das três ações reescreve o que foi gravado. Cada uma acrescenta
/// um fato ao registro, e esta tela mostra sempre o estado mais recente.
/// Cancelar é aqui mesmo, em dois toques no mesmo botão — sem tela própria
/// e sem explicação: o lançamento sai das contas e o registro guarda que
/// ele existiu (RN-995).
class EntryDetailPage extends ConsumerWidget {
  /// Cria a tela do lançamento [entryId].
  const new({required this.entryId, super.key});

  /// O lançamento à vista.
  final String entryId;

  static const _gap = SizedBox(height: CajuiSpacing.sm);

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    entryDetailViewModelProvider(entryId),
  )) {
    EntryDetailLoading() => const LoadingPage(title: 'Lançamento'),
    // Cancelado: não há mais o que mostrar, e a tela já está fechando.
    EntryDetailGone() => const SizedBox.shrink(),
    final EntryDetailReady state => CajuiScreen(
      title: 'Lançamento',
      onBack: context.back,
      children: [
        CajuiStatCard(
          label: state.entry.description,
          cents: state.entry.amount.cents,
          large: true,
          caption: state.caption,
        ),
        ...EntryDetailSections.payment(state.book, state.entry),
        ...EntryDetailSections.reversals(state.book, state.entry, state.today),
        const SizedBox(height: CajuiSpacing.section),
        ..._actions(context, ref, state),
      ],
    ),
  };

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    EntryDetailReady state,
  ) => [
    CajuiButton(
      label: 'Corrigir',
      expand: true,
      onPressed: () => context
          .coordinator(ledgerCoordinatorProvider)
          .openCorrection(state.book, state.entry),
    ),
    if (state.canReverse) ...[
      _gap,
      CajuiButton(
        label: 'Registrar estorno',
        variant: CajuiButtonVariant.secondary,
        expand: true,
        onPressed: () => context
            .coordinator(ledgerCoordinatorProvider)
            .openReversal(state.entry),
      ),
    ],
    _gap,
    ..._cancelButtons(context, ref, confirming: state.confirmingCancel),
  ];

  /// Armado, o botão muda de cara e ganha um "Manter" ao lado: desistir é
  /// tão fácil quanto confirmar.
  List<Widget> _cancelButtons(
    BuildContext context,
    WidgetRef ref, {
    required bool confirming,
  }) {
    final model = ref.read(entryDetailViewModelProvider(entryId).notifier);
    return [
      CajuiButton(
        label: confirming ? 'Confirmar o cancelamento' : 'Cancelar lançamento',
        variant: confirming
            ? CajuiButtonVariant.destructive
            : CajuiButtonVariant.ghost,
        expand: true,
        onPressed: confirming ? () => _cancel(context, model) : model.armCancel,
      ),
      if (confirming) ...[
        _gap,
        CajuiButton(
          label: 'Manter',
          variant: CajuiButtonVariant.ghost,
          expand: true,
          onPressed: model.keep,
        ),
      ],
    ];
  }

  /// O som de feito e o fechamento são da tela; gravar é do ViewModel.
  static Future<void> _cancel(
    BuildContext context,
    EntryDetailViewModel model,
  ) async {
    final coordinator = context.coordinator(ledgerCoordinatorProvider);
    final feedback = CajuiFeedbackScope.of(context);
    if (!await model.confirmCancel()) return;
    feedback.saved();
    coordinator.close();
  }
}
