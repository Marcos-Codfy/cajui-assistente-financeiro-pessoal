import 'package:cajui/src/features/home/application/home_view.dart';
import 'package:cajui/src/features/home_widget/application/home_screen.dart';
import 'package:cajui/src/features/home_widget/application/home_snapshot.dart';
import 'package:cajui/src/features/home_widget/application/home_snapshot_provider.dart';
import 'package:cajui/src/features/home_widget/application/home_widget_providers.dart';
import 'package:cajui/src/features/home_widget/application/widget_placement.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:cajui/src/features/review/application/review_providers.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';
import '../review/review_entries.dart';

final class _CountingScreen implements HomeScreen {
  final published = <HomeSnapshot>[];

  @override
  Future<void> publish(HomeSnapshot snapshot) async => published.add(snapshot);

  @override
  Future<WidgetPlacement> placement() async => WidgetPlacement.unavailable;

  @override
  Future<void> pin() async {}
}

String _brl(int cents) => MoneyFormat.brl(Money.fromCents(cents));

void main() {
  late _CountingScreen screen;

  ProviderContainer open(List<LedgerEvent> events) {
    final container = ProviderContainer(
      overrides: [
        ...testOverrides(journal: MemoryLedgerJournal(events)),
        homeScreenProvider.overrideWithValue(screen),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<HomeSnapshot> snapshotOf(ProviderContainer container) async {
    await container.read(ledgerProvider.future);
    await container.read(reviewedEntriesProvider.future);
    // Numa variável antes de devolver: no `return` de uma função assíncrona,
    // o tipo inferido para `read` vira `FutureOr`, e o Riverpod se perde.
    final snapshot = container.read(homeSnapshotProvider);
    return snapshot!;
  }

  setUp(() => screen = _CountingScreen());

  test('RN-872 RN-1136 · o widget diz o saldo real, o mesmo do Painel, e '
      'quantas contas faltam', () async {
    final container = open(samplePlanEvents);
    final snapshot = await snapshotOf(container);
    final money = container.read(homeViewProvider)!.money;

    expect(snapshot.label, 'Meu saldo');
    expect(snapshot.amount, MoneyFormat.brl(money.balance.amount));
    expect(snapshot.caption, startsWith('${money.open.length} contas'));
    expect(snapshot.validUntil, LocalDate(2026, 9, 30));
  });

  test('RN-843 · saldo negativo não vai para a tela do celular: mostra o que '
      'falta pagar e manda abrir o app', () async {
    final container = open([
      ...samplePlanEvents,
      EntryRecorded(reviewEntry('reforma', categoryId: 'home', cents: 900000)),
    ]);
    final snapshot = await snapshotOf(container);
    final money = container.read(homeViewProvider)!.money;

    expect(money.balance.amount.isNegative, isTrue);
    expect(snapshot.label, 'Falta pagar');
    expect(snapshot.amount, MoneyFormat.brl(money.toPay));
    expect(snapshot.caption, contains('Abra o Cajuí'));
  });

  test('RN-111 · o widget do vale leva o saldo do vale, à parte do número '
      'do mês, e nunca somado a ele', () async {
    final container = open(samplePlanEvents);
    final snapshot = await snapshotOf(container);

    expect(snapshot.voucherLabel, 'Saldo do vale');
    expect(snapshot.voucherAmount, _brl(65000));
    expect(snapshot.amount, isNot(snapshot.voucherAmount));
    expect(snapshot.toMap()['voucherAmount'], _brl(65000));
  });

  test('sem vale, o widget do vale não recebe número nenhum', () async {
    final snapshot = await snapshotOf(open(const []));

    expect(snapshot.voucherLabel, isNull);
    expect(snapshot.voucherAmount, isNull);
  });

  test(
    'RN-872 · sem plano, o widget mostra o saldo do que está lançado',
    () async {
      final snapshot = await snapshotOf(open(const []));

      expect(snapshot.label, 'Meu saldo');
      expect(snapshot.amount, _brl(0));
      expect(snapshot.validUntil, LocalDate(2026, 9, 30));
    },
  );

  test(
    'RN-870 · o retrato leva o dia de cada gasto que espera revisão',
    () async {
      final snapshot = await snapshotOf(open(reviewWeek));

      expect(snapshot.reviewDates, [
        testToday.addDays(-1),
        testToday.addDays(-3),
      ]);
      expect(snapshot.toMap()['reviewDates'], ['2026-09-19', '2026-09-17']);
    },
  );

  test('o mesmo retrato não atravessa o canal duas vezes', () async {
    final container = open(const []);
    final snapshot = await snapshotOf(container);
    final publisher = container.read(homeSnapshotPublisherProvider);

    await publisher.publish(snapshot);
    await publisher.publish(snapshot);
    await publisher.publish(null);

    expect(screen.published, [snapshot]);
  });

  test(
    'em segundo plano, o retrato espera o livro e o revisto abrirem',
    () async {
      final container = open(reviewWeek);

      await container
          .read(homeSnapshotPublisherProvider)
          .publishFrom(container);

      expect(screen.published.single.reviewDates, hasLength(2));
    },
  );
}
