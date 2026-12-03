import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/presentation/reversal/reversal_state.dart';
import 'package:cajui/src/features/ledger/presentation/reversal/reversal_view_model.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/card_fixtures.dart';
import '../../support/test_scope.dart';

void main() {
  late ProviderContainer container;
  late Entry entry;

  ReversalState state() => container.read(reversalViewModelProvider(entry));
  ReversalEditing form() => state() as ReversalEditing;
  ReversalViewModel model() =>
      container.read(reversalViewModelProvider(entry).notifier);
  Future<List<Reversal>> reversals() async =>
      (await container.read(ledgerProvider.future)).reversals;

  setUp(() async {
    entry = cardPurchase();
    container = ProviderContainer(
      overrides: testOverrides(
        journal: cardJournal(testCard(), purchases: [entry]),
      ),
    );
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
    container.listen(reversalViewModelProvider(entry), (_, _) {});
  });

  test('RN-209 · abre com o valor inteiro que ainda pode voltar, no dia de '
      'hoje', () {
    expect(form().cents, 80000);
    expect(form().on, testToday);
    expect(form().methodId, 'card-1');
    expect(form().isSplit, isFalse);
    expect(form().methods.single.label, startsWith('Voltou por '));
  });

  test(
    'RN-209 · a devolução em parte é gravada, e a tela pode fechar',
    () async {
      model().changeAmount(30000);

      await model().save();

      expect(state(), isA<ReversalSaved>());
      expect(
        (await reversals()).single.line.amount,
        const Money.fromCents(30000),
      );
    },
  );

  test('E-ENTRY-04 · voltar mais do que foi pago é recusado com a frase do '
      'catálogo, e nada é gravado', () async {
    model().changeAmount(90000);

    await model().save();

    expect(form().problem?.code, ErrorCode.entry04);
    expect(form().saving, isFalse);
    expect(await reversals(), isEmpty);
  });

  test('E-ENTRY-04 · "estornar o que resta" põe de volta o valor que ainda '
      'pode voltar', () async {
    model().changeAmount(90000);
    await model().save();
    final revision = form().revision;

    model().resolve(ErrorCode.entry04, 0);

    expect(form().cents, 80000);
    expect(form().problem, isNull);
    expect(form().revision, revision + 1);
  });

  test('o segundo toque em "Registrar estorno" antes de gravar não estorna '
      'de novo', () async {
    await Future.wait([model().save(), model().save()]);

    expect(await reversals(), hasLength(1));
  });

  test('valor zero não grava', () async {
    model().changeAmount(0);

    await model().save();

    expect(form().canSave, isFalse);
    expect(await reversals(), isEmpty);
  });
}
