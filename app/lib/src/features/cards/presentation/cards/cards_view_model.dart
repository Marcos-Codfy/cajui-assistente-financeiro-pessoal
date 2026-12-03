import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/cards/presentation/cards/cards_state.dart';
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
    final cards = ref.watch(ledgerProvider).value?.cards ?? const [];
    final canRegister = ref.watch(ledgerUplinkProvider).isPaired;
    if (cards.isEmpty) return CardsEmpty(canRegister: canRegister);
    final finances = ref.watch(financesProvider);
    final month = ref.watch(todayProvider).budgetMonth;
    return CardsWallet(
      canRegister: canRegister,
      lines: [for (final card in cards) _line(finances, card, month)],
    );
  }

  static CardLine _line(
    Finances? finances,
    CreditCard card,
    BudgetMonth month,
  ) {
    final usage = finances?.cardUsage(card, month);
    final planned = finances?.plannedOnCard(card, month) ?? Money.zero;
    final spent = finances?.spentOnCard(card, month) ?? Money.zero;
    return (
      card: card,
      usage: usage,
      hasLimit: usage != null && usage.limit.isPositive,
      usageText: _usageText(card, usage, planned: planned, spent: spent),
      alert: _alert(card, usage),
    );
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
      // Sem limite não há sobra, mas a compra no cartão aparece aqui, e não
      // só dentro da fatura.
      return '${spent.isPositive ? used : ''}$bills$days';
    }
    // A sobra desconta as contas do mês no cartão: elas vão cair nele.
    final left = usage.left - planned;
    final sobra = left.isNegative
        ? 'passou ${BrlFormatter.format(-left.cents)}'
        : 'sobra ${BrlFormatter.format(left.cents)}';
    return '$used$bills$sobra · $days';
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
