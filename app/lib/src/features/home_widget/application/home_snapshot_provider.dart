import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/home_widget/application/home_snapshot.dart';
import 'package:cajui/src/features/home_widget/application/widget_bill.dart';
import 'package:cajui/src/features/home_widget/application/widget_bills.dart';
import 'package:cajui/src/features/home_widget/application/widget_voucher.dart';
import 'package:cajui/src/features/money/application/balance_words.dart';
import 'package:cajui/src/features/review/application/review_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O retrato que vai para o widget da tela inicial e para o aviso de
/// domingo; `null` enquanto o livro abre.
///
/// **É o único lugar que diz de onde sai o número do widget.** Ele sai de
/// [homeViewProvider] — o mesmo mês que o Início mostra primeiro —, e as
/// contas a vencer, de [WidgetBills]. O publicador, o canal e o lado nativo
/// só repassam o que ele disser.
final homeSnapshotProvider = Provider<HomeSnapshot?>((ref) {
  final view = ref.watch(homeViewProvider);
  final finances = ref.watch(financesProvider);
  if (view == null || finances == null) return null;
  final review = ref.watch(reviewItemsProvider);
  return _HomeWords.of(
    view,
    reviewDates: [for (final entry in review) entry.occurredOn],
    bills: WidgetBills.upcoming(finances, today: view.today),
  );
});

/// As frases do widget: o saldo real e, embaixo, o que falta pagar, com as
/// mesmas palavras do Painel (ADR-034).
abstract final class _HomeWords {
  static HomeSnapshot of(
    HomeView view, {
    required List<LocalDate> reviewDates,
    required List<WidgetBill> bills,
  }) {
    final (label, amount, caption) = _words(view);
    final voucher = WidgetVoucher.of(view);
    return HomeSnapshot(
      label: label,
      amount: MoneyFormat.brl(amount),
      caption: caption,
      validUntil: view.budget.month.lastDay,
      reviewDates: reviewDates,
      bills: bills,
      voucherLabel: voucher?.label,
      voucherAmount: voucher?.amount,
    );
  }

  static (String, Money, String) _words(HomeView view) {
    final money = view.money;
    final bills = BalanceWords.toPayCaption(money);
    // O negativo mora dentro do app: na tela do celular, quem olha de lado
    // veria (RN-843).
    if (money.balance.amount.isNegative) {
      return (
        'Falta pagar',
        money.toPay,
        '$bills. Abra o Cajuí para ver o saldo.',
      );
    }
    return (BalanceWords.balance, money.balance.amount, bills);
  }
}
