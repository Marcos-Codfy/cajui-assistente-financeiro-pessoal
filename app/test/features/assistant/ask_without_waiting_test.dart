import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/ledger/application/entry_draft.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/slow_uplink.dart';
import '../../support/test_scope.dart';

/// RN-915 · a pergunta só espera a sincronização quando há lançamento daqui
/// que o servidor não tem; a resposta de uma ação não espera o livro.
void main() {
  late SlowUplink uplink;
  late ScriptedAssistant assistant;
  late FakeEar ear;
  late ProviderContainer container;

  setUp(() async {
    uplink = SlowUplink();
    ear = FakeEar();
    assistant = ScriptedAssistant(const [AssistantAnswered('Certo.')]);
    container = ProviderContainer(
      overrides: [
        ...testOverrides(
          assistant: assistant,
          uplink: uplink,
          journal: MemoryLedgerJournal(),
        ),
        voiceListenerProvider.overrideWithValue(ear),
      ],
    )..listen(assistantProvider, (_, _) {});
    addTearDown(container.dispose);
    await container.read(ledgerProvider.future);
  });

  Future<void> record() async {
    final book = await container.read(ledgerProvider.future);
    final result = await container
        .read(ledgerProvider.notifier)
        .record(
          EntryDraft(
            amountCents: 1500,
            description: 'Padaria',
            category: book.categoryOf('bakery'),
            method: book.methodOf('pix'),
            occurredOn: testToday,
          ),
        );
    expect(result.valueOrNull, isNotNull);
  }

  Future<void> synced() async {
    final ledger = container.read(ledgerProvider.notifier);
    await ledger.quietSync.request(container.read(ledgerProvider).value!);
  }

  AssistantTalking talk() =>
      container.read(assistantProvider) as AssistantTalking;
  Future<void> ask() =>
      container.read(assistantProvider.notifier).ask('Quanto sobra?');

  test('sem nada pendente, a pergunta sai na hora, com a sincronização '
      'ainda no ar', () async {
    await synced();
    uplink.hold();

    await ask();

    expect(talk().exchanges, hasLength(1));
    await pumpEventQueue();
    expect(uplink.runs, 2, reason: 'o resto sincroniza por trás');
    uplink.release();
    await synced();
  });

  test('com lançamento que não subiu, a pergunta espera ele chegar ao '
      'servidor', () async {
    await synced();
    uplink.hold();
    await record();
    final asking = ask();
    await pumpEventQueue();
    expect(assistant.asked, isEmpty);

    uplink.release();
    await asking;

    expect(uplink.entries, hasLength(1));
    expect(assistant.asked, hasLength(1));
  });

  test('lançado no meio de uma sincronização: espera a próxima, que o '
      'leva', () async {
    await synced();
    uplink.hold();
    await record();
    await pumpEventQueue();
    await record();
    final asking = ask();

    uplink.release();
    await asking;

    expect(uplink.entries, hasLength(2));
  });

  test('lançado no meio de uma sincronização, e a próxima falha: continua '
      'pendente, e a pergunta espera', () async {
    await synced();
    uplink.hold();
    await record();
    await pumpEventQueue();
    await record();
    uplink
      ..release()
      ..hold();
    await pumpEventQueue();
    uplink
      ..offline = true
      ..release();
    await pumpEventQueue();
    uplink
      ..offline = false
      ..hold();

    final asking = ask();
    await pumpEventQueue();
    expect(assistant.asked, isEmpty);

    uplink.release();
    await asking;
    expect(assistant.asked, hasLength(1));
  });

  test('a primeira pergunta depois de abrir ainda não sabe o que o servidor '
      'tem: espera uma vez', () async {
    uplink.hold();
    final asking = ask();
    await pumpEventQueue();
    expect(assistant.asked, isEmpty);

    uplink.release();
    await asking;
    expect(assistant.asked, hasLength(1));
  });

  test('sem rede, a sincronização que falha não segura a pergunta, e o '
      'lançamento continua pendente', () async {
    await synced();
    uplink.offline = true;
    await record();

    await ask();
    expect(assistant.asked, hasLength(1));

    uplink
      ..offline = false
      ..hold();
    final asking = ask();
    await pumpEventQueue();
    expect(assistant.asked, hasLength(1), reason: 'agora espera');
    uplink.release();
    await asking;
    expect(uplink.entries, hasLength(1));
  });

  test('na conversa por voz, o que falta já sobe enquanto a pessoa '
      'fala', () async {
    await synced();
    uplink.offline = true;
    await record();
    await pumpEventQueue();
    uplink.offline = false;
    container.listen(voiceTalkProvider, (_, _) {});

    await container.read(voiceTalkProvider.notifier).start();
    ear.say(const HeardPartial('Quanto'));
    await pumpEventQueue();

    expect(uplink.entries, hasLength(1), reason: 'antes de a frase acabar');
    expect(assistant.asked, isEmpty);
  });

  test('ADR-021 · a resposta de uma ação aparece com o livro ainda '
      'descendo, e o Desfazer espera por ele', () async {
    const action = AssistantActionDone(
      kind: 'recorded',
      id: 'ia-1',
      label: 'Padaria',
      amountCents: 5000,
    );
    assistant.replies = const [
      AssistantAnswered('Lancei.', actions: [action]),
    ];
    await synced();
    uplink.hold();

    await ask();
    expect((talk().lastReply! as AssistantAnswered).actions, const [
      action,
    ], reason: 'sem esperar a descida');

    bool? undone;
    final undoing = container
        .read(assistantProvider.notifier)
        .undo(action)
        .then((done) => undone = done);
    await pumpEventQueue();
    expect(undone, isNull);

    uplink
      ..offline = true
      ..release();
    await undoing;
    expect(undone, isFalse, reason: 'não desceu, então nada foi desfeito');
  });
}
