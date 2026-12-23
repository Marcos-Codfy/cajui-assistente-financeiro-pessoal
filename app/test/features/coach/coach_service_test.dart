import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_undo.dart';
import 'package:cajui/src/features/budget/application/book_finances.dart';
import 'package:cajui/src/features/coach/application/coach_service.dart';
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

void main() {
  late ProviderContainer phone;

  setUp(() async {
    phone = ProviderContainer(
      overrides: testOverrides(journal: MemoryLedgerJournal(samplePlanEvents)),
    );
    addTearDown(phone.dispose);
    await phone.read(ledgerProvider.future);
    await phone
        .read(moneyServiceProvider)
        .informBalance(const Money.fromCents(200000));
  });

  CoachService service() => phone.read(coachServiceProvider);
  MoneyFacts money() => phone.read(financesProvider)!.money;
  int balance() => phone.read(moneyNowProvider)!.balance.amount.cents;
  Future<bool> undo(String kind, String id) => phone.read(
    assistantUndoProvider,
  )(AssistantActionDone(kind: kind, id: id, label: '', amountCents: 0));

  Future<SavingsGoal> trip() async {
    await service().defineGoal(
      name: 'Viagem',
      target: const Money.fromCents(90000),
    );
    return money().openGoals.single.goal;
  }

  test('RN-1141 · guardar tira do saldo; tirar da meta devolve', () async {
    final goal = await trip();
    expect(balance(), 200000, reason: 'criar a meta não move dinheiro');

    await service().save(goal, const Money.fromCents(30000));
    expect(balance(), 170000);
    expect(money().openGoals.single.percent, 33);

    expect(await service().takeOut(goal, const Money.fromCents(10000)), isTrue);
    expect(balance(), 180000);
  });

  test('RN-1141 · tirar mais do que há não grava nada', () async {
    final goal = await trip();
    await service().save(goal, const Money.fromCents(5000));

    expect(await service().takeOut(goal, const Money.fromCents(5001)), isFalse);
    expect(money().openGoals.single.saved.cents, 5000);
    expect(balance(), 195000);
  });

  test('RN-1140 · mudar a meta guarda o que já havia, e encerrar a tira da '
      'lista', () async {
    final goal = await trip();
    await service().save(goal, const Money.fromCents(30000));
    await service().defineGoal(
      name: 'Praia',
      target: const Money.fromCents(60000),
      known: goal,
    );
    final changed = money().openGoals.single;
    expect((changed.goal.name, changed.percent), ('Praia', 50));

    await service().defineGoal(
      name: 'Praia',
      target: changed.goal.target,
      known: changed.goal,
      isClosed: true,
    );
    expect(money().openGoals, isEmpty);
    expect(balance(), 170000, reason: 'o guardado continua fora da conta');
  });

  test(
    'RN-1150 · a lembrança apagada some, e apagar de novo não grava',
    () async {
      await phone
          .read(ledgerProvider.notifier)
          .append(
            MoneyFactKept(
              CoachNoted(
                CoachNote(
                  id: 'n1',
                  kind: CoachNoteKind.memory,
                  text: 'Recebo por quinzena',
                  definedAt: DateTime.utc(2020),
                ),
              ),
            ),
          );
      expect(money().openNotes, hasLength(1));
      expect(await undo('note', 'n1'), isTrue);
      expect(money().openNotes, isEmpty);
      expect(await undo('note', 'n1'), isFalse);
    },
  );

  test('desfazer o que a Juju guardou devolve o dinheiro uma vez só', () async {
    final goal = await trip();
    await service().save(goal, const Money.fromCents(30000));
    final id = money().deposits.single.id;

    await undo('saved', id);
    await undo('saved', id);

    expect(balance(), 200000);
    expect(money().openGoals.single.saved, Money.zero);
  });

  test('o que ainda não chegou ao celular não se desfaz', () async {
    expect(await undo('saved', 'x'), isFalse);
    expect(await undo('settled', 'x'), isFalse);
  });
}
