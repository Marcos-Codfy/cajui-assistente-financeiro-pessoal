import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/failure_presenter.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/ledger/presentation/reversal/reversal_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel do estorno de uma compra (RN-209 a RN-211, ADR-002).
///
/// Abre com o que ainda pode voltar: devolução inteira é o caso comum, e sai
/// em um toque. O limite quem confere é o domínio (RN-210); aqui só se
/// transforma a recusa na frase do catálogo.
class ReversalViewModel extends Notifier<ReversalState> {
  /// Cria o ViewModel do estorno de [_entry].
  new(this._entry);

  final Entry _entry;

  /// O livro é lido na hora, e não observado: um livro novo no meio do
  /// preenchimento não pode apagar o que a pessoa digitou.
  LedgerBook get _book => ref.read(ledgerProvider).requireValue;

  @override
  ReversalState build() {
    final today = ref.watch(todayProvider);
    // Virar o dia com a tela aberta só move o limite do calendário.
    return switch (stateOrNull) {
      final ReversalEditing form => form.copyWith(today: today),
      final ReversalSaved saved => saved,
      null => _opened(today),
    };
  }

  ReversalEditing _opened(LocalDate today) {
    final methodId = _firstReversible();
    return ReversalEditing(
      entry: _entry,
      methods: [
        for (final line in _entry.paymentLines)
          (
            id: line.paymentMethodId,
            label: 'Voltou por ${_book.methodOf(line.paymentMethodId).name}',
          ),
      ],
      methodId: methodId,
      cents: _remaining(methodId).cents,
      on: ref.read(clockProvider).today(),
      today: today,
    );
  }

  /// Troca a forma de pagamento, e o valor passa a ser o que ainda pode
  /// voltar por ela.
  void chooseMethod(String methodId) {
    if (state case final ReversalEditing form) {
      state = form.copyWith(methodId: methodId);
      _setAmount(_remaining(methodId).cents);
    }
  }

  /// A pessoa digitou outro valor.
  void changeAmount(int cents) => _edit((form) => form.copyWith(cents: cents));

  /// A pessoa escolheu outro dia.
  void changeDay(LocalDate day) => _edit((form) => form.copyWith(on: day));

  /// As saídas do `E-ENTRY-04`: estornar o que resta, ou só corrigir o
  /// valor. Qualquer outra recusa só se fecha.
  void resolve(ErrorCode code, int action) {
    if (code == ErrorCode.entry04 && action == 0) {
      if (state case ReversalEditing(:final methodId)) {
        _setAmount(_remaining(methodId).cents);
      }
      return;
    }
    _edit((form) => form.copyWith(problem: null));
  }

  /// Grava o estorno. A trava segura o segundo toque: dois toques antes de
  /// a tela fechar gravavam o dinheiro voltando duas vezes.
  Future<void> save() async {
    final form = state;
    if (form is! ReversalEditing || form.saving || !form.canSave) return;
    state = form.copyWith(saving: true);
    final result = await ref
        .read(ledgerProvider.notifier)
        .reverse(
          entry: _entry,
          paymentMethodId: form.methodId,
          amount: Money.fromCents(form.cents),
          occurredOn: form.on,
        );
    // A tela pode ter fechado durante a gravação.
    if (!ref.mounted) return;
    state = switch (result.failureOrNull) {
      final Failure failure => form.copyWith(
        problem: FailurePresenter.present(failure),
      ),
      null => ReversalSaved(form),
    };
  }

  void _setAmount(int cents) => _edit(
    (form) =>
        form.copyWith(cents: cents, problem: null, revision: form.revision + 1),
  );

  void _edit(ReversalEditing Function(ReversalEditing form) change) {
    if (state case final ReversalEditing form) state = change(form);
  }

  Money _remaining(String methodId) => _book.reversibleOn(_entry, methodId);

  /// A primeira forma de pagamento que ainda tem o que voltar.
  String _firstReversible() => _entry.paymentLines
      .map((line) => line.paymentMethodId)
      .firstWhere(
        (id) => _remaining(id).isPositive,
        orElse: () => _entry.paymentLines.first.paymentMethodId,
      );
}

/// O ViewModel do estorno, um por compra. Descartado ao fechar a tela: cada
/// abertura começa com o que ainda pode voltar.
final NotifierProviderFamily<ReversalViewModel, ReversalState, Entry>
reversalViewModelProvider = NotifierProvider.autoDispose.family(
  ReversalViewModel.new,
);
