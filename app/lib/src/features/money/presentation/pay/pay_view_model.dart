import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/today_controller.dart';
import 'package:cajui/src/features/money/application/money_service.dart';
import 'package:cajui/src/features/money/presentation/pay/pay_form.dart';
import 'package:cajui/src/features/money/presentation/pay/pay_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show NotifierProviderFamily;

/// O ViewModel de "Paguei" (ADR-002): o valor já vem o da conta, porque é o
/// caso comum, e a pessoa muda quando a luz veio diferente.
class PayViewModel extends Notifier<PayState> {
  /// Cria o ViewModel do pagamento de [_item].
  new(this._item);

  final Obligation _item;

  /// Por onde uma conta costuma sair da conta do banco. O vale não paga
  /// conta, e cartão paga pela fatura.
  static const _offered = ['pix', 'debit', 'bank-slip', 'cash'];

  // O livro muda quando o próprio pagamento grava: refazer o formulário a
  // partir dele apagaria o que a pessoa já escolheu, por isso só se lê.
  @override
  PayState build() {
    final book = ref.read(ledgerProvider).value;
    final today = ref.read(todayProvider);
    final methods = book == null ? const <PaymentMethod>[] : _methods(book);
    return PayEditing(
      PayForm(
        cents: _item.open.cents,
        method: methods.firstOrNull,
        on: today,
        today: today,
        methods: methods,
        likely: switch (_item.likelyEntryId) {
          final id? => book?.entryOf(id),
          null => null,
        },
      ),
    );
  }

  static List<PaymentMethod> _methods(LedgerBook book) => [
    for (final id in _offered)
      ...book.paymentMethods.where((method) => method.id == id),
  ];

  /// O valor pago mudou.
  void changeAmount(int cents) => _edit(state.form.copyWith(cents: cents));

  /// Por onde saiu.
  void chooseMethod(PaymentMethod method) =>
      _edit(state.form.copyWith(method: method));

  /// O dia do pagamento.
  void chooseDay(LocalDate day) => _edit(state.form.copyWith(on: day));

  void _edit(PayForm form) {
    if (state is PayEditing) state = PayEditing(form);
  }

  /// Lança o pagamento.
  Future<void> save() async {
    if (state is! PayEditing || !state.canSave) return;
    final form = state.form;
    state = PaySaving(form);
    final result = await ref
        .read(moneyServiceProvider)
        .pay(
          _item,
          amount: Money.fromCents(form.cents),
          method: form.method!,
          on: form.on,
        );
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => PaySaved(form),
      Err(:final failure) => PayEditing(form, problem: failure),
    };
  }

  /// "É este": o pagamento já estava lançado, e só faltava dizer.
  Future<void> confirmLikely() async {
    final form = state.form;
    final entry = form.likely;
    if (state is! PayEditing || entry == null) return;
    state = PaySaving(form);
    await ref.read(moneyServiceProvider).confirm(_item, entry.id);
    if (ref.mounted) state = PaySaved(form);
  }
}

/// O ViewModel de "Paguei", um por conta. Descartado ao fechar a tela.
final NotifierProviderFamily<PayViewModel, PayState, Obligation>
payViewModelProvider = NotifierProvider.autoDispose.family(PayViewModel.new);
