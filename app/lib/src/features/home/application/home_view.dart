import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

/// O que o Início mostra, já respondido pelo domínio: o saldo real,
/// quanto ainda se deve, os cartões que pedem atenção e a sugestão de
/// contas. A tela só lê; nenhuma conta é feita aqui.
@immutable
final class HomeView {
  /// Cria a visão.
  const new({
    required this.today,
    required this.budget,
    required this.money,
    required this.record,
    required this.owed,
    required this.hasPlan,
    required this.nextStep,
    required this.entriesThisMonth,
    this.voucherBalance = Money.zero,
    this.hasDebts = false,
    this.suggestion,
    this.cardsNearLimit = const [],
  });

  /// A visão de [book] em [today].
  factory of(Finances finances, LedgerBook book, LocalDate today) {
    final month = today.budgetMonth;
    return HomeView(
      today: today,
      budget: finances.budgetFor(month),
      money: finances.moneyOn(today),
      record: finances.recordOf(month),
      owed: finances.owedOn(today),
      voucherBalance: book.voucher.balance,
      hasPlan: !finances.plan.isEmpty,
      nextStep: NextStep.of(finances, today),
      hasDebts: finances.debts.isNotEmpty,
      entriesThisMonth: book.entries
          .where((entry) => entry.occurredOn.budgetMonth == month)
          .length,
      suggestion: finances.suggestion(today),
      cardsNearLimit: [
        for (final card in book.activeCards)
          if (finances.cardUsage(card, month)?.alert == CardUsageAlert.high)
            card.name,
      ],
    );
  }

  /// O dia de hoje.
  final LocalDate today;

  /// O previsto e o gasto do mês corrente, por categoria.
  final MonthBudget budget;

  /// O saldo real, o que falta pagar e o que fica depois (RN-1136).
  final MoneyNow money;

  /// O que entrou e saiu de verdade no mês.
  final MonthRecord record;

  /// Quanto ainda se deve, somando dívidas e parcelas de cartão.
  final Money owed;

  /// O saldo do vale, pelo que está lançado (RN-123).
  final Money voucherBalance;

  /// Se há plano: salários, contas, vale ou dízimo.
  final bool hasPlan;

  /// A próxima atitude (RN-1151).
  final NextStep nextStep;

  /// Se há dívida cadastrada, mesmo quitada: "tudo quitado" não é "nenhuma
  /// dívida".
  final bool hasDebts;

  /// Quantos lançamentos o mês tem.
  final int entriesThisMonth;

  /// "Minhas contas" sugeridas, quando cabe sugerir (RN-1050).
  final PlanSuggestion? suggestion;

  /// Os cartões que passaram de 80% do limite no mês (RN-1020).
  final List<String> cardsNearLimit;
}

/// A visão do Início; nula enquanto o livro abre.
final homeViewProvider = Provider<HomeView?>((ref) {
  final finances = ref.watch(financesProvider);
  final book = ref.watch(ledgerProvider).value;
  if (finances == null || book == null) return null;
  return HomeView.of(finances, book, ref.watch(todayProvider));
});
