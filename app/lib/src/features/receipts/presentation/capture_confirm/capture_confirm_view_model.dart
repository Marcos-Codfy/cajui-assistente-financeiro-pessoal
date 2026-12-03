import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/application/capture_draft.dart';
import 'package:cajui/src/features/receipts/presentation/capture/capture_view_model.dart';
import 'package:cajui/src/features/receipts/presentation/capture_confirm/capture_confirm_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel da conferência de um comprovante (ADR-002, sharing-flow).
///
/// É um passo da cena de captura: monta o rascunho que o formulário mostra
/// e repassa cada decisão — lançado, para depois, descartado — ao
/// ViewModel da captura, que fecha este comprovante e segue a fila. A
/// captura não tem um caminho próprio para gravar: quem grava é o mesmo
/// formulário do lançamento à mão.
class CaptureConfirmViewModel extends Notifier<CaptureConfirmState> {
  /// Cria o ViewModel da conferência de [capture].
  new(this.capture);

  /// A captura em conferência.
  final Capture capture;

  @override
  CaptureConfirmState build() {
    final book = ref.watch(ledgerProvider).value;
    if (book == null) return const CaptureConfirmLoading();
    final draft = switch (stateOrNull) {
      CaptureConfirmReady(:final draft) => draft,
      _ => CaptureDraft.of(capture, book: book),
    };
    return CaptureConfirmReady(
      draft: draft,
      book: book,
      today: ref.read(clockProvider).today(),
    );
  }

  CaptureViewModel get _capture => ref.read(captureProvider.notifier);

  /// O lançamento foi gravado pelo formulário: a captura fecha e aprende.
  Future<void> confirmed(Entry entry) => _capture.confirmed(capture, entry);

  /// "Conferir depois", e também o voltar: guarda, não perde nada.
  Future<void> defer() => _capture.defer(capture);

  /// "Descartar": só apaga a foto guardada no app — o comprovante continua
  /// onde estava.
  Future<void> discard() => _capture.discard(capture);
}

/// O ViewModel da conferência, um por captura. Descartado quando a cena da
/// captura troca de comprovante.
final NotifierProviderFamily<
  CaptureConfirmViewModel,
  CaptureConfirmState,
  Capture
>
captureConfirmViewModelProvider = NotifierProvider.autoDispose.family(
  CaptureConfirmViewModel.new,
);
