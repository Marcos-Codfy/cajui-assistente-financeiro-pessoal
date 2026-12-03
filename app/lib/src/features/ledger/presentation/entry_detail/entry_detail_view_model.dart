import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/ledger/presentation/entry_detail/entry_detail_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel do detalhe de um lançamento (ADR-002).
///
/// Nenhuma ação reescreve o que foi gravado: cada uma acrescenta um fato ao
/// registro (RN-208 a RN-211). Cancelar é em dois toques no mesmo botão — o
/// primeiro arma, o segundo cancela (RN-995) —, e quem guarda o botão armado
/// é este ViewModel.
class EntryDetailViewModel extends Notifier<EntryDetailState> {
  /// Cria o ViewModel do lançamento [_entryId].
  new(this._entryId);

  final String _entryId;

  /// Segura o segundo toque em "Confirmar o cancelamento" enquanto o
  /// primeiro grava: cancelar duas vezes acrescentava dois fatos.
  bool _cancelling = false;

  @override
  EntryDetailState build() {
    final book = ref.watch(ledgerProvider).value;
    if (book == null) return const EntryDetailLoading();
    final entry = book.entryOf(_entryId);
    if (entry == null) return const EntryDetailGone();
    final today = ref.watch(todayProvider);
    final category = book.categoryOf(entry.categoryId).name;
    // O botão armado sobrevive a um livro novo: sincronizar no meio da
    // confirmação não pode desarmá-lo por baixo do dedo.
    final before = stateOrNull;
    return EntryDetailReady(
      book: book,
      entry: entry,
      today: today,
      caption: '$category · ${DateLabels.day(entry.occurredOn, today: today)}',
      canReverse: _canReverse(book, entry),
      confirmingCancel: before is EntryDetailReady && before.confirmingCancel,
    );
  }

  /// Primeiro toque em "Cancelar lançamento": arma o botão.
  void armCancel() => _confirming(true);

  /// "Manter": desistir é tão fácil quanto confirmar.
  void keep() => _confirming(false);

  /// Segundo toque: o lançamento sai das contas, e o registro guarda que
  /// ele existiu. Devolve se cancelou — só então a tela fecha.
  Future<bool> confirmCancel() async {
    final current = state;
    if (_cancelling) return false;
    if (current is! EntryDetailReady || !current.confirmingCancel) {
      return false;
    }
    _cancelling = true;
    await ref
        .read(ledgerProvider.notifier)
        .cancel(_entryId, reason: 'Cancelado pela pessoa');
    return true;
  }

  void _confirming(bool confirming) {
    if (state case final EntryDetailReady ready) {
      state = ready.withConfirming(confirming: confirming);
    }
  }

  static bool _canReverse(LedgerBook book, Entry entry) =>
      entry.installmentPlan == null &&
      entry.paymentLines.any(
        (line) => book.reversibleOn(entry, line.paymentMethodId).isPositive,
      );
}

/// O ViewModel do detalhe, um por lançamento. Descartado ao fechar a tela.
final NotifierProviderFamily<EntryDetailViewModel, EntryDetailState, String>
entryDetailViewModelProvider = NotifierProvider.autoDispose.family(
  EntryDetailViewModel.new,
);
