import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_providers.dart';
import 'package:cajui/src/features/receipts/application/capture.dart';
import 'package:cajui/src/features/receipts/application/capture_route.dart';
import 'package:cajui/src/features/receipts/presentation/capture/capture_view_model.dart';
import 'package:cajui/src/features/receipts/presentation/not_an_expense/not_an_expense_state.dart';
import 'package:design_system/design_system.dart' show BrlFormatter;
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel do comprovante que não é despesa (ADR-002, RN-756, RN-759).
///
/// Diz se é fatura ou transferência entre contas, monta a frase do que foi
/// lido e acompanha a escolha do cartão. Quem diz qual fatura está aberta
/// e quanto falta é a tela do cartão; daqui só se leva até lá. Cada saída
/// fecha a captura pelo ViewModel da captura, que segue a fila.
class NotAnExpenseViewModel extends Notifier<NotAnExpenseState> {
  /// Cria o ViewModel do comprovante [capture].
  new(this.capture);

  /// O comprovante lido.
  final Capture capture;

  EntryProposal get _proposal => capture.proposal;

  CaptureViewModel get _capture => ref.read(captureProvider.notifier);

  @override
  NotAnExpenseState build() {
    final cards = ref.watch(ledgerProvider).value?.cards ?? const [];
    // O livro mudar por baixo não desfaz a escolha nem a ida à fatura.
    final previous = switch (stateOrNull) {
      final NotAnExpenseReady ready => ready,
      _ => null,
    };
    final isCardPayment =
        CaptureRoute.kindOf(_proposal) == DocumentKind.statementPayment;
    return NotAnExpenseReady(
      isCardPayment: isCardPayment,
      inDoubt: _proposal.documentKind.value == null,
      readSummary: _readSummary(),
      cardChoices: isCardPayment && cards.length > 1 ? cards : const [],
      card: previous?.card ?? (cards.length == 1 ? cards.single : null),
      visited: previous?.visited ?? false,
    );
  }

  /// O que foi lido, para a pessoa conferir antes de abrir a fatura.
  String _readSummary() {
    final amount = _proposal.amount.value;
    if (amount == null) return '';
    final on = _proposal.occurredOn.value;
    final today = ref.read(clockProvider).today();
    final day = on == null ? '' : ', ${DateLabels.day(on, today: today)}';
    return 'Li ${BrlFormatter.format(amount.cents)}$day. ';
  }

  NotAnExpenseReady _with({CreditCard? card, bool? visited}) {
    final current = switch (state) {
      final NotAnExpenseReady ready => ready,
    };
    return NotAnExpenseReady(
      isCardPayment: current.isCardPayment,
      inDoubt: current.inDoubt,
      readSummary: current.readSummary,
      cardChoices: current.cardChoices,
      card: card ?? current.card,
      visited: visited ?? current.visited,
    );
  }

  /// A pessoa escolheu de qual cartão é a fatura.
  void chooseCard(CreditCard card) => state = _with(card: card);

  /// A pessoa voltou da fatura: a saída principal passa a ser "Pronto".
  void statementVisited() => state = _with(visited: true);

  /// "Pronto": o pagamento foi registrado na fatura; a captura fecha.
  Future<void> done() => _capture.closed(capture);

  /// "Não lançar".
  Future<void> discard() => _capture.discard(capture);

  /// "É uma despesa": a mesma captura, na conferência de lançamento.
  void treatAsExpense() => _capture.treatAsExpense();

  /// O voltar: guarda em "Para conferir".
  Future<void> defer() => _capture.defer(capture);
}

/// O ViewModel do comprovante que não é despesa, um por captura. Descartado
/// quando a cena da captura troca de comprovante.
final NotifierProviderFamily<NotAnExpenseViewModel, NotAnExpenseState, Capture>
notAnExpenseViewModelProvider = NotifierProvider.autoDispose.family(
  NotAnExpenseViewModel.new,
);
