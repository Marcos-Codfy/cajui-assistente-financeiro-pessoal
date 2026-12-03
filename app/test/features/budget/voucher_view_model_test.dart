import 'package:cajui/src/features/budget/presentation/voucher/voucher_state.dart';
import 'package:cajui/src/features/budget/presentation/voucher/voucher_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/ledger/infrastructure/no_ledger_uplink.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/test_scope.dart';

/// O crédito de R$ 170,00 do exemplo da RN-123.
final LedgerEvent _credit = IncomeReceived(
  IncomeReceipt(
    id: 'credito',
    tender: Tender.mealVoucher,
    amount: const Money.fromCents(17000),
    receivedOn: testToday,
  ),
);

void main() {
  late ProviderContainer container;

  Future<void> open({
    List<LedgerEvent> events = const [],
    bool paired = true,
  }) async {
    container = ProviderContainer(
      overrides: testOverrides(
        journal: MemoryLedgerJournal(events),
        uplink: paired ? null : const NoLedgerUplink(),
      ),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(voucherViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  }

  VoucherViewModel voucher() =>
      container.read(voucherViewModelProvider.notifier);
  VoucherReady ready() =>
      container.read(voucherViewModelProvider) as VoucherReady;

  test('BL-079 · o saldo parte do que entrou, e o campo, que mostra o mesmo '
      'número, ainda não dá acerto', () async {
    await open(events: [_credit]);

    expect(ready().balance, const Money.fromCents(17000));
    expect(ready().canCheck, isTrue);
    expect(ready().canSettle, isFalse);
  });

  test(r'RN-123 · a operadora diz R$ 162,10: o Cajui acerta −R$ 7,90, e o '
      'aviso diz o saldo novo', () async {
    await open(events: [_credit]);

    voucher().type(16210);
    expect(ready().canSettle, isTrue);
    await voucher().settle();

    final book = await container.read(ledgerProvider.future);
    expect(book.voucherAdjustments.single.amount, const Money.fromCents(-790));
    expect(ready().balance, const Money.fromCents(16210));
    expect(ready().settled, const Money.fromCents(16210));
    expect(ready().saving, isFalse);
    expect(ready().adjustments, hasLength(1));
  });

  test('RN-123 · zerar é um acerto, e depois o vale foi todo usado', () async {
    await open(events: [_credit]);

    voucher().type(0);
    await voucher().settle();

    expect(ready().balance, Money.zero);
    expect(
      ready().balanceCaption,
      'O vale foi todo usado, pelo que está lançado.',
    );
  });

  test(
    'sem crédito nenhum, o saldo zero não diz que o vale foi usado',
    () async {
      await open();

      expect(
        ready().balanceCaption,
        startsWith('Ainda não há crédito do vale'),
      );
    },
  );

  test('o segundo toque em "Acertar" não grava outro acerto', () async {
    await open(events: [_credit]);
    voucher().type(16210);

    await Future.wait([voucher().settle(), voucher().settle()]);

    final book = await container.read(ledgerProvider.future);
    expect(book.voucherAdjustments, hasLength(1));
  });

  test('dispensar o aviso o tira da tela', () async {
    await open(events: [_credit]);
    voucher().type(16210);
    await voucher().settle();

    voucher().dismissSettled();

    expect(ready().settled, isNull);
  });

  test('na consulta pela web, o vale só se lê: sem conferência', () async {
    await open(events: [_credit], paired: false);

    expect(ready().canCheck, isFalse);
  });
}
