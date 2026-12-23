import 'package:cajui/src/core/format/date_labels.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/cards/application/statement_view.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel da carteira de cartões (ADR-002).
///
/// No Cajui o cartão é **por onde se paga**, nunca o que se gastou: o uso do
/// mês vem do domínio (RN-301, RN-330) e aqui só vira frase. Não há ação que
/// grave: os toques da tela só abrem outras telas, pelo coordinator.
class CardsViewModel extends Notifier<CardsState> {
  @override
  CardsState build() {
    final book = ref.watch(ledgerProvider).value;
    final canRegister = ref.watch(ledgerUplinkProvider).isPaired;
    if (book == null || book.activeCards.isEmpty) {
      return CardsEmpty(canRegister: canRegister);
    }
    final finances = ref.watch(financesProvider);
    final today = ref.watch(todayProvider);
    final lines = [
      for (final card in book.activeCards) _line(book, finances, card, today),
    ];
    return CardsWallet(
      canRegister: canRegister,
      lines: lines,
      toPay: lines.fold(Money.zero, (sum, line) => sum + line.toPay),
      next: lines.fold(Money.zero, (sum, line) => sum + line.next),
    );
  }

  static CardLine _line(
    LedgerBook book,
    Finances? finances,
    CreditCard card,
    LocalDate today,
  ) {
    final month = today.budgetMonth;
    final usage = finances?.cardUsage(card, month);
    final planned = finances?.plannedOnCard(card, month) ?? Money.zero;
    final spent = finances?.spentOnCard(card, month) ?? Money.zero;
    final [closed, open] = StatementView.current(book, card, today);
    return (
      card: card,
      usage: usage,
      hasLimit: usage != null && usage.limit.isPositive,
      toPay: closed.openBalance,
      next: open.openBalance,
      statementText: _statementText(closed, open),
      usageText: _usageText(card, usage, planned: planned, spent: spent),
      alert: _alert(card, usage),
    );
  }

  static String _statementText(StatementView closed, StatementView open) {
    final toPay = closed.openBalance;
    final now = toPay.isPositive
        ? '${BrlFormatter.format(toPay.cents)} a pagar até '
              '${DateLabels.dayMonth(closed.cycle.dueOn)}'
        : closed.paid.isPositive
        ? 'Fatura paga'
        : 'Nada a pagar agora';
    return '$now · próxima ${BrlFormatter.format(open.openBalance.cents)}';
  }

  /// O uso do mês em texto; sem limite informado, os dias do cartão.
  static String _usageText(
    CreditCard card,
    CardMonthUsage? usage, {
    required Money planned,
    required Money spent,
  }) {
    final days = 'fecha dia ${card.closingDay} · vence dia ${card.dueDay}';
    // As contas de "Minhas contas" pagas neste cartão: sem esta linha, a
    // assinatura cadastrada no cartão não aparecia em lugar nenhum.
    final bills = planned.isPositive
        ? 'contas do mês ${BrlFormatter.format(planned.cents)} · '
        : '';
    final used = 'Usei ${BrlFormatter.format(spent.cents)} este mês · ';
    if (usage == null) {
      // Sem limite não há o que restar, mas a compra no cartão aparece aqui, e não
      // só dentro da fatura.
      return '${spent.isPositive ? used : ''}$bills$days';
    }
    // O que resta desconta as contas do mês no cartão: elas vão cair nele.
    final left = usage.left - planned;
    final free = left.isNegative
        ? 'passou ${BrlFormatter.format(-left.cents)}'
        : 'restam ${BrlFormatter.format(left.cents)}';
    return '$used$bills$free · $days';
  }

  /// O aviso do cartão que passou da metade ou de 80% do limite no mês
  /// (RN-1020). Descreve, não alarma.
  static CardAlert? _alert(CreditCard card, CardMonthUsage? usage) {
    if (usage == null) return null;
    final percent = usage.percent ?? 0;
    return switch (usage.alert) {
      CardUsageAlert.none => null,
      CardUsageAlert.half => (
        what: '${card.name}: $percent% do limite usado este mês.',
        meaning: null,
      ),
      CardUsageAlert.high => (
        what: '${card.name} passou de 80% do limite este mês.',
        meaning:
            'Usado ${BrlFormatter.format(usage.used.cents)} de '
            '${BrlFormatter.format(usage.limit.cents)}.',
      ),
    };
  }
}

/// O ViewModel da carteira. Descartado ao fechar a tela.
final NotifierProvider<CardsViewModel, CardsState> cardsViewModelProvider =
    NotifierProvider.autoDispose(CardsViewModel.new);
