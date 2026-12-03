import 'package:cajui/src/core/presentation/loading_page.dart';
import 'package:cajui/src/features/ledger/presentation/entry_form/entry_form_page.dart';
import 'package:cajui/src/features/ledger/presentation/entry_form/entry_form_view_model.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/capture_confirm_state.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/capture_confirm_view_model.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/widgets/capture_header.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A tela de conferência de um comprovante (sharing-flow).
///
/// É o mesmo formulário do lançamento à mão, já preenchido com o que a
/// leitura resolveu e com o candidato mais provável onde ela ficou em
/// dúvida: a pessoa bate o olho e confirma com um toque. A captura não tem
/// um caminho próprio para gravar — e por isso não tem como gravar algo que
/// o lançamento à mão recusaria.
class CaptureConfirmPage extends ConsumerWidget {
  /// Cria a conferência de [capture], com [waiting] ainda na fila.
  const new({required this.capture, this.waiting = 0, super.key});

  /// A captura a conferir.
  final Capture capture;

  /// Quantos comprovantes esperam depois deste.
  final int waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(captureConfirmViewModelProvider(capture))) {
      CaptureConfirmLoading() => const LoadingPage(
        title: 'Conferir comprovante',
      ),
      CaptureConfirmReady() && final ready => _form(ready, () => _of(ref)),
    };
  }

  /// O ViewModel é lido na hora do toque, e não guardado: ele é refeito
  /// quando o livro muda — e muda justamente ao gravar o lançamento.
  CaptureConfirmViewModel _of(WidgetRef ref) =>
      ref.read(captureConfirmViewModelProvider(capture).notifier);

  Widget _form(
    CaptureConfirmReady state,
    CaptureConfirmViewModel Function() viewModel,
  ) {
    return ProviderScope(
      overrides: [initialDraftProvider.overrideWithValue(state.draft)],
      child: EntryFormPage(
        title: 'Conferir comprovante',
        // Voltar é o caminho seguro: guarda para depois, não perde nada.
        onBack: () => viewModel().defer(),
        onSaved: (entry) => viewModel().confirmed(entry),
        header: (context, edit) => Consumer(
          // O cabeçalho sabe o que está no campo para não oferecer de novo.
          builder: (context, ref, _) => CaptureHeader(
            capture: capture,
            book: state.book,
            edit: edit,
            today: state.today,
            selectedCategoryId: ref.watch(entryFormProvider).draft.category?.id,
          ),
        ),
        extraActions: _actions(viewModel),
      ),
    );
  }

  /// Guardar para depois e descartar, cada um em um toque. Descartar só
  /// apaga a foto guardada no app — o comprovante continua onde estava.
  List<Widget> _actions(CaptureConfirmViewModel Function() viewModel) => [
    CajuiButton(
      label: 'Conferir depois',
      variant: CajuiButtonVariant.secondary,
      expand: true,
      onPressed: () => viewModel().defer(),
    ),
    CajuiButton(
      label: 'Descartar',
      variant: CajuiButtonVariant.ghost,
      expand: true,
      onPressed: () => viewModel().discard(),
    ),
  ];
}
