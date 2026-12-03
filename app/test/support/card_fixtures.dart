import 'package:cajui/src/features/ledger/application/default_catalog.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';

import 'memory_ledger_journal.dart';
import 'sample_plan.dart';
import 'test_scope.dart';

/// O cartão dos testes de ViewModel: fecha dia 25, vence dia 5.
CreditCard testCard({int? limitCents, String name = 'Cartão da casa'}) =>
    CreditCard.create(
      id: 'card-1',
      name: name,
      closingDay: 25,
      dueDay: 5,
      creditLimit: limitCents == null ? null : Money.fromCents(limitCents),
    ).valueOrNull!;

/// Mercado de [cents] à vista no cartão, em 12/09: fatura aberta hoje.
Entry cardPurchase({int cents = 80000, String id = 'mercado'}) => Entry.create(
  id: id,
  description: 'Mercado do mês',
  amount: Money.fromCents(cents),
  occurredOn: LocalDate(2026, 9, 12),
  category: DefaultCatalog.emptyBook.categoryOf('groceries'),
  today: testToday,
  paymentLines: [
    PaymentLine(
      paymentMethodId: 'card-1',
      kind: PaymentMethodKind.creditCard,
      amount: Money.fromCents(cents),
    ),
  ],
).valueOrNull!;

/// O livro do plano de exemplo com [card] e as compras [purchases].
MemoryLedgerJournal cardJournal(
  CreditCard card, {
  List<Entry> purchases = const [],
}) => MemoryLedgerJournal([
  ...samplePlanEvents,
  CardDefined(id: 'card-fact-1', card: card),
  for (final entry in purchases) EntryRecorded(entry),
]);
