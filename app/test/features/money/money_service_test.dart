import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/money/application/money_now_provider.dart';
import 'package:cajui/src/features/money/application/money_service.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';
import '../review/review_entries.dart';

/// O saldo real de ponta a ponta no app (ADR-034): o que a pessoa informa,
/// o que ela diz que pagou e o que ela desfaz.
void main() {
  late ProviderContainer phone;

  Future<void> open([List<LedgerEvent>? events]) async {
    phone = ProviderContainer(
      overrides: testOverrides(
        journal: MemoryLedgerJournal(events ?? samplePlanEvents),
      ),
    );
    addTearDown(phone.dispose);
    await phone.read(ledgerProvider.future);
  }

  MoneyService service() => phone.read(moneyServiceProvider);
  MoneyNow money() => phone.read(moneyNowProvider)!;
  int balance() => money().balance.amount.cents;
  Obligation bill(String name) =>
      money().obligations.singleWhere((item) => item.name == name);
  Future<LedgerBook> book() => phone.read(ledgerProvider.future);
  PaymentMethod pix() => DefaultCatalog.paymentMethods.first;

  Future<Result<void>> pay(Obligation item, int cents) => service().pay(
    item,
    amount: Money.fromCents(cents),
    method: pix(),
    on: testToday,
  );

  test('RN-1131 · o saldo informado vale no lugar do que estava lançado, e o '
      'gasto seguinte sai dele', () async {
    await open([
      ...samplePlanEvents,
      EntryRecorded(reviewEntry('feira', categoryId: 'groceries', cents: 5000)),
    ]);

    await service().informBalance(const Money.fromCents(200000));
    expect(balance(), 200000, reason: 'a feira de hoje já está no saldo');

    await phone
        .read(ledgerProvider.notifier)
        .append(
          EntryRecorded(
            reviewEntry('padaria', categoryId: 'groceries', cents: 1000),
          ),
        );
    expect(balance(), 199000);
  });

  test('RN-1132 RN-1133 · a conta só sai do saldo quando a pessoa diz que '
      'pagou, e aí deixa de faltar', () async {
    await open();
    await service().informBalance(const Money.fromCents(200000));
    final toPay = money().toPay;

    expect(balance(), 200000);
    expect((await pay(bill('Aluguel'), 110000)).isOk, isTrue);

    expect(balance(), 90000);
    expect(bill('Aluguel').isPaid, isTrue);
    expect(money().toPay, toPay - const Money.fromCents(110000));
    expect((await book()).entries.single.description, 'Aluguel');
  });

  test('a conta que veio com outro valor é paga pelo valor dela, e não sobra '
      'diferença em aberto', () async {
    await open();

    await pay(bill('Internet'), 8750);

    expect(bill('Internet').isPaid, isTrue);
    expect(bill('Internet').open, Money.zero);
  });

  test('desfazer o "Paguei" devolve a conta e o dinheiro', () async {
    await open();
    await service().informBalance(const Money.fromCents(200000));
    await pay(bill('Aluguel'), 110000);
    expect(MoneyService.canUndo(bill('Aluguel'), await book()), isTrue);

    await service().undo(bill('Aluguel'));

    expect(bill('Aluguel').isPaid, isFalse);
    expect(balance(), 200000);
    expect((await book()).entries, isEmpty);
  });

  test('RN-1135 · "é este" marca o que já estava lançado, sem descontar de '
      'novo; desfazer solta a conta e mantém o gasto', () async {
    await open([
      ...samplePlanEvents,
      EntryRecorded(
        reviewEntry('pago', categoryId: 'rent', cents: 110000, daysAgo: 1),
      ),
    ]);
    final before = balance();
    expect(bill('Aluguel').likelyEntryId, isNotNull);

    await service().confirm(bill('Aluguel'), bill('Aluguel').likelyEntryId!);
    expect(bill('Aluguel').isPaid, isTrue);
    expect(balance(), before);

    await service().undo(bill('Aluguel'));
    expect(bill('Aluguel').isPaid, isFalse);
    expect(balance(), before);
    expect((await book()).entries, hasLength(1));
  });

  test('pagar de novo depois de desfazer funciona: o fato mais novo '
      'vence, mesmo com o relógio parado', () async {
    await open([
      ...samplePlanEvents,
      EntryRecorded(
        reviewEntry('pago', categoryId: 'rent', cents: 110000, daysAgo: 1),
      ),
    ]);
    final id = bill('Aluguel').likelyEntryId!;

    await service().confirm(bill('Aluguel'), id);
    await service().undo(bill('Aluguel'));
    await service().confirm(bill('Aluguel'), id);

    expect(bill('Aluguel').isPaid, isTrue);
  });

  test('RN-201 · valor zero é recusado, e a conta continua em '
      'aberto', () async {
    await open();

    expect((await pay(bill('Aluguel'), 0)).isOk, isFalse);
    expect(bill('Aluguel').isPaid, isFalse);
    expect((await book()).entries, isEmpty);
  });

  test('o vale não entra no saldo (RN-111)', () async {
    await open();

    expect(balance(), 0);
    expect(phone.read(homeViewProvider)!.voucherBalance.cents, 65000);
  });
}
