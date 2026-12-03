import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/cards/application/statement_view.dart';
import 'package:cajui/src/features/cards/presentation/statement/statement_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel da fatura de um cartão (ADR-002).
///
/// A fatura é uma **visão** das compras, nunca uma despesa (RN-330): sai
/// sempre refeita do livro. Pagar a fatura é uma liquidação, que não
/// acrescenta nada às despesas do mês (RN-340).
class StatementViewModel extends Notifier<StatementState> {
  /// Cria o ViewModel da fatura do cartão dado.
  new(this._card);

  final CreditCard _card;

  @override
  StatementState build() {
    final book = ref.watch(ledgerProvider).value;
    if (book == null) return StatementLoading(_card.name);
    final today = ref.watch(todayProvider);
    final card = book.cards.firstWhere(
      (each) => each.id == _card.id,
      orElse: () => _card,
    );
    return StatementReady(
      card: card,
      book: book,
      limit: StatementView.limitOf(book, card, today),
      parts: [
        for (final view in StatementView.current(book, card, today))
          if (!view.statement.total.isZero)
            (view: view, title: _titleOf(view, today)),
      ],
    );
  }

  /// Registra que [amount] da fatura de [view] foi pago.
  Future<void> settle(StatementView view, Money amount) => ref
      .read(ledgerProvider.notifier)
      .settleStatement(
        card: _card,
        dueMonth: view.cycle.dueMonth,
        amount: amount,
      );

  static String _titleOf(StatementView view, LocalDate today) {
    final due = DateLabels.long(view.cycle.dueOn);
    return view.isClosedOn(today)
        ? 'Fatura fechada · vence em $due'
        : 'Fatura aberta · fecha em '
              '${DateLabels.long(view.cycle.closesOn)}, vence em $due';
  }
}

/// O ViewModel da fatura, um por cartão. Descartado ao fechar a tela.
final NotifierProviderFamily<StatementViewModel, StatementState, CreditCard>
statementViewModelProvider = NotifierProvider.autoDispose.family(
  StatementViewModel.new,
);
