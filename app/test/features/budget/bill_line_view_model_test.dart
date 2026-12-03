import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/bill_line_state.dart';
import 'package:cajui/src/features/budget/presentation/bill_line/bill_line_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/sample_plan.dart';
import '../../support/test_scope.dart';

BillLineDraft _draft({String? id, int cents = 9990, int? dueDay}) => (
  id: id,
  name: ' Internet ',
  cents: cents,
  group: LineGroup.fixedBill,
  categoryId: 'rent',
  methodId: null,
  note: '  ',
  dueDay: dueDay,
);

void main() {
  late ProviderContainer container;

  BillLineViewModel line() =>
      container.read(billLineViewModelProvider.notifier);
  BillLineState state() => container.read(billLineViewModelProvider);
  Future<BudgetPlan> plan() async =>
      BookFinances.of(await container.read(ledgerProvider.future)).plan;

  setUp(() async {
    container = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(samplePlanEvents)),
    );
    addTearDown(container.dispose);
    // Mantém o ViewModel vivo: ele é descartado quando ninguém o escuta.
    container.listen(billLineViewModelProvider, (_, _) {});
    await container.read(ledgerProvider.future);
  });

  test('entrega as categorias e as formas de pagamento do livro', () {
    final editing = state() as BillLineEditing;

    expect(editing.categories.map((c) => c.id), contains('rent'));
    expect(editing.methods, isNotEmpty);
  });

  test('a linha nova entra no plano com identificador novo, nome e '
      'observação limpos, e a tela pode fechar', () async {
    final before = (await plan()).lines.length;

    await line().save(_draft());

    expect(state(), isA<BillLineSaved>());
    final lines = (await plan()).lines;
    expect(lines, hasLength(before + 1));
    final saved = lines.singleWhere((l) => l.id == 'id-0');
    expect(saved.name, 'Internet');
    expect(saved.note, isNull);
    expect(saved.amount, const Money.fromCents(9990));
  });

  test('mudar uma linha guarda o vencimento que ela já tinha', () async {
    final rent = (await plan()).lines.firstWhere((l) => l.name == 'Aluguel');

    await line().save(_draft(id: rent.id, dueDay: rent.dueDay));

    final changed = (await plan()).lines.singleWhere((l) => l.id == rent.id);
    expect(changed.name, 'Internet');
    expect(changed.dueDay, rent.dueDay);
  });

  test('valor negativo é recusado pelo domínio: nada grava, e a tela '
      'continua aberta', () async {
    final before = await plan();

    await line().save(_draft(cents: -1));

    expect(state(), isA<BillLineEditing>());
    expect((await plan()).lines, hasLength(before.lines.length));
  });

  test('tirar a linha a tira do plano', () async {
    final rent = (await plan()).lines.firstWhere((l) => l.name == 'Aluguel');

    await line().delete(rent.id);

    expect(state(), isA<BillLineSaved>());
    expect((await plan()).lines.map((l) => l.id), isNot(contains(rent.id)));
  });

  test('o segundo toque em "Salvar" não cadastra outra linha', () async {
    final before = (await plan()).lines.length;

    await Future.wait([line().save(_draft()), line().save(_draft())]);

    expect((await plan()).lines, hasLength(before + 1));
  });
}
