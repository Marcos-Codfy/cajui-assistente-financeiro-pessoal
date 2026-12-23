import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/application/income_service.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/presentation/capture/capture_view_model.dart';
import 'package:cajui/src/features/receipts/presentation/income_capture/income_capture_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel do comprovante de dinheiro que entrou (ADR-002, RN-758).
///
/// Preenche os campos com o que foi lido, pergunta ao domínio se o valor e
/// o dia parecem um salário do plano e grava pelo caso de uso da renda. As
/// outras saídas — é despesa, para depois, descartar — vão ao ViewModel da
/// captura, que segue a fila.
class IncomeCaptureViewModel extends Notifier<IncomeCaptureState> {
  /// Cria o ViewModel do comprovante [capture].
  new(this.capture);

  /// O comprovante lido.
  final Capture capture;

  EntryProposal get _proposal => capture.proposal;

  CaptureViewModel get _capture => ref.read(captureProvider.notifier);

  @override
  IncomeCaptureState build() {
    final today = ref.watch(todayProvider);
    // O dia virar com a tela aberta não pode apagar o que a pessoa corrigiu.
    final previous = stateOrNull;
    return _state(
      previous?.form ?? _initialForm(),
      today: today,
      saving: previous is IncomeCaptureSaving,
    );
  }

  /// O que foi lido, e o salário que o valor e o dia parecem ser (RN-758).
  IncomeForm _initialForm() {
    final cents = _proposal.amount.value?.cents ?? 0;
    final on = _proposal.occurredOn.value ?? capture.source.receivedOn;
    final finances = ref.read(financesProvider);
    final looksLike = finances == null || cents == 0
        ? null
        : finances.salaryLike(Money.fromCents(cents), on);
    return (
      cents: cents,
      on: on,
      tender: _proposal.paymentKind.value?.tender ?? Tender.cash,
      salaryId: looksLike?.id,
    );
  }

  IncomeCaptureState _state(
    IncomeForm form, {
    required LocalDate today,
    bool saving = false,
  }) {
    final inDoubt = _proposal.documentKind.value == null;
    final salaries = form.tender == Tender.cash
        ? ref.read(financesProvider)?.plan.salaries ?? const <IncomeSource>[]
        : const <IncomeSource>[];
    if (saving) {
      return IncomeCaptureSaving(
        form: form,
        inDoubt: inDoubt,
        salaryChoices: salaries,
        today: today,
      );
    }
    return IncomeCaptureEditing(
      form: form,
      inDoubt: inDoubt,
      salaryChoices: salaries,
      today: today,
      canRecord: form.cents > 0 && form.on != null,
      twin: _twin(form),
    );
  }

  /// O salário que já entrou por outro caminho contaria duas vezes.
  IncomeReceipt? _twin(IncomeForm form) {
    final on = form.on;
    if (on == null || form.cents == 0) return null;
    return PossibleDuplicate.receivedNear(
      ref.read(ledgerProvider).value?.receipts ?? const [],
      amount: Money.fromCents(form.cents),
      receivedOn: on,
      tender: form.tender,
    );
  }

  void _edit(IncomeForm Function(IncomeForm form) change) {
    if (state is IncomeCaptureSaving) return;
    state = _state(change(state.form), today: state.today);
  }

  /// A pessoa corrigiu o valor.
  void setAmount(int cents) => _edit(
    (form) => (
      cents: cents,
      on: form.on,
      tender: form.tender,
      salaryId: form.salaryId,
    ),
  );

  /// A pessoa escolheu outro dia.
  void setDate(LocalDate on) => _edit(
    (form) => (
      cents: form.cents,
      on: on,
      tender: form.tender,
      salaryId: form.salaryId,
    ),
  );

  /// "Na conta" ou "No vale".
  void setTender(Tender tender) => _edit(
    (form) => (
      cents: form.cents,
      on: form.on,
      tender: tender,
      salaryId: form.salaryId,
    ),
  );

  /// Marca o salário; tocar de novo desmarca, e vira dinheiro extra do mês.
  void toggleSalary(String id) => _edit(
    (form) => (
      cents: form.cents,
      on: form.on,
      tender: form.tender,
      salaryId: form.salaryId == id ? null : id,
    ),
  );

  /// Grava a entrada e fecha a captura. [onRecorded] é chamado assim que a
  /// renda fica gravada, antes de a fila andar: é a hora do retorno de
  /// "guardado".
  Future<void> record({void Function()? onRecorded}) async {
    final current = state;
    final on = current.form.on;
    if (current is! IncomeCaptureEditing || !current.canRecord || on == null) {
      return;
    }
    // Lidos antes de esperar: a tela pode sair enquanto grava.
    final queue = _capture;
    final income = ref.read(incomeServiceProvider);
    state = _state(current.form, today: current.today, saving: true);
    try {
      await income.receiveIncome(
        tender: current.form.tender,
        amount: Money.fromCents(current.form.cents),
        receivedOn: on,
        salaryId: current.form.salaryId,
        id: capture.source.id,
      );
      onRecorded?.call();
      await queue.closed(capture);
    } finally {
      if (ref.mounted) state = _state(current.form, today: current.today);
    }
  }

  /// "É uma despesa": a mesma captura, na conferência de lançamento.
  void treatAsExpense() => _capture.treatAsExpense();

  /// O voltar: guarda em "Para conferir".
  Future<void> defer() => _capture.defer(capture);

  /// "Descartar".
  Future<void> discard() => _capture.discard(capture);
}

/// O ViewModel do dinheiro que entrou, um por captura. Descartado quando a
/// cena da captura troca de comprovante.
final NotifierProviderFamily<
  IncomeCaptureViewModel,
  IncomeCaptureState,
  Capture
>
incomeCaptureViewModelProvider = NotifierProvider.autoDispose.family(
  IncomeCaptureViewModel.new,
);
