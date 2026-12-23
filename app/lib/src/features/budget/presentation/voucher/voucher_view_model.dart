import 'package:cajui/src/features/budget/application/income_service.dart';
import 'package:cajui/src/features/budget/presentation/voucher/voucher_state.dart';
import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_uplink.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ViewModel do vale (ADR-002): o saldo que o Cajui calcula e a
/// conferência com o app da operadora (RN-123, BL-079).
///
/// O vale é outra moeda e nunca se soma ao dinheiro (RN-111). O saldo do
/// Cajui é conta — o que entrou de vale menos o que foi pago com ele —, e a
/// operadora é quem sabe de verdade: quando os dois discordam, acertar é
/// admitir o número dela. O acerto não é gasto nem renda.
class VoucherViewModel extends Notifier<VoucherState> {
  // Ficam fora do estado porque o acerto muda o livro, e o `build` refeito
  // não pode esquecer o que foi digitado nem o aviso de que deu certo.
  /// O que a pessoa digitou; `null` enquanto o campo mostra o saldo do
  /// Cajui, que é de onde ele parte.
  int? _typed;
  bool _saving = false;
  Money? _settled;

  static String _brl(Money amount) => BrlFormatter.format(amount.cents);

  @override
  VoucherState build() {
    final view = ref.watch(homeViewProvider);
    final book = ref.watch(ledgerProvider).value;
    if (view == null || book == null) return const VoucherLoading();
    final voucher = book.voucher;
    return VoucherReady(
      month: view.budget.month,
      balance: voucher.balance,
      balanceCaption: _balanceCaption(book),
      monthVoucher: view.budget.voucher,
      coveredCaption:
          '${_brl(_spentOnVoucher(book, view.budget.month))} gastos no vale '
          'neste mês',
      canCheck: ref.watch(ledgerUplinkProvider).isPaired,
      canSettle: !voucher.adjustmentTo(_actual(book)).isZero,
      adjustments: book.voucherAdjustments.reversed.take(3).toList(),
      saving: _saving,
      settled: _settled,
    );
  }

  /// O que já saiu do vale no mês.
  static Money _spentOnVoucher(LedgerBook book, BudgetMonth month) => book
      .entries
      .where((entry) => entry.occurredOn.budgetMonth == month)
      .expand((entry) => entry.paymentLines)
      .where((line) => line.tender == Tender.mealVoucher)
      .fold(Money.zero, (sum, line) => sum + line.amount);

  /// O saldo que a operadora mostra, como está no campo.
  Money _actual(LedgerBook book) =>
      Money.fromCents(_typed ?? book.voucher.balance.cents);

  /// O que o saldo quer dizer, sem afirmar o que o livro não sabe: zero
  /// sem crédito nenhum não é o mesmo que zero depois de gastar tudo.
  static String _balanceCaption(LedgerBook book) {
    final voucher = book.voucher;
    if (voucher.overdrawn.isPositive) {
      return 'Os pagamentos no vale passaram ${_brl(voucher.overdrawn)} do '
          'que entrou, pelo que está lançado. Confira com a operadora abaixo.';
    }
    if (voucher.balance.isPositive) {
      return 'Pelo que está lançado: o que entrou de vale menos o que foi '
          'pago com ele. Não se soma ao dinheiro.';
    }
    final credited =
        book.receipts.any((r) => r.tender == Tender.mealVoucher) ||
        book.voucherAdjustments.isNotEmpty;
    return credited
        ? 'O vale foi todo usado, pelo que está lançado.'
        : 'Ainda não há crédito do vale registrado. Se a operadora mostra '
              'saldo, acerte abaixo.';
  }

  /// O campo da operadora mudou para [cents].
  void type(int cents) {
    _typed = cents;
    ref.invalidateSelf();
  }

  /// Dispensa o aviso de que o saldo foi acertado.
  void dismissSettled() {
    _settled = null;
    ref.invalidateSelf();
  }

  /// Acerta o saldo do vale para o número do campo (RN-123). Saldo que já
  /// bate não gera fato nenhum, e a trava segura o segundo toque.
  Future<void> settle() async {
    final book = ref.read(ledgerProvider).value;
    if (_saving || book == null) return;
    final actual = _actual(book);
    _saving = true;
    ref.invalidateSelf();
    await ref
        .read(incomeServiceProvider)
        .setVoucherBalance(actual, reason: 'Saldo do app da operadora');
    // A tela pode ter fechado durante a gravação: o fato já está no livro,
    // e mexer no estado de um provider descartado lança erro.
    if (!ref.mounted) return;
    _saving = false;
    _settled = actual;
    ref.invalidateSelf();
  }
}

/// O ViewModel do vale. Descartado ao fechar a tela.
final NotifierProvider<VoucherViewModel, VoucherState>
voucherViewModelProvider = NotifierProvider.autoDispose(VoucherViewModel.new);
