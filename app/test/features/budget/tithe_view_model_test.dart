import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_state.dart';
import 'package:cajui/src/features/budget/presentation/tithe/tithe_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_book.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/ledger_event.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;

  TitheViewModel tithe() => container.read(titheViewModelProvider.notifier);
  TitheState state() => container.read(titheViewModelProvider);
  Future<LedgerBook> book() => container.read(ledgerProvider.future);

  setUp(() async {
    container = ProviderContainer(overrides: testOverrides());
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(titheViewModelProvider, (_, _) {});
    await book();
  });

  test('sem plano, as fichas são "Não pago", 5% e 10%, e "Não pago" vem '
      'marcado', () {
    final options = (state() as TitheChoosing).options;

    expect(options.map((option) => option.label), ['Não pago', '5%', '10%']);
    expect(options.where((option) => option.selected).single.basisPoints, 0);
  });

  test('o nome da ficha com fração usa vírgula: 12,5%', () {
    expect(TitheViewModel.labelOf(1250), '12,5%');
    expect(TitheViewModel.labelOf(1000), '10%');
    expect(TitheViewModel.labelOf(0), 'Não pago');
  });

  test('escolher 10% grava no plano, e a tela pode fechar', () async {
    await tithe().choose(1000);

    expect(state(), isA<TitheSaved>());
    final plan = BookFinances.of(await book()).plan;
    expect(plan.titheBasisPoints, 1000);
  });

  test('o segundo toque antes de gravar não grava outro plano', () async {
    await Future.wait([tithe().choose(1000), tithe().choose(500)]);

    final current = await book();
    expect(current.budgetPlans, hasLength(1));
    expect(BookFinances.of(current).plan.titheBasisPoints, 1000);
  });

  test('a escolha não apaga o resto do plano', () async {
    await container
        .read(ledgerProvider.notifier)
        .append(
          BudgetDefined(
            BudgetPlan(
              voucher: const Money.fromCents(50000),
              definedAt: DateTime.utc(2026, 9),
            ),
          ),
        );

    await tithe().choose(500);

    final plan = BookFinances.of(await book()).plan;
    expect(plan.titheBasisPoints, 500);
    expect(plan.voucher, const Money.fromCents(50000));
  });
}
