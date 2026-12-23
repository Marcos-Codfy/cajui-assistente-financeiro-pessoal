import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// Parar a resposta e perguntar de novo, no ViewModel da conversa.
void main() {
  late ScriptedAssistant assistant;
  late ProviderContainer container;

  void open(List<AssistantReply> replies, {List<String> pieces = const []}) {
    assistant = ScriptedAssistant(replies, pieces: pieces);
    container = ProviderContainer(
      overrides: testOverrides(
        assistant: assistant,
        journal: MemoryLedgerJournal(),
      ),
    )..listen(assistantProvider, (_, _) {});
    addTearDown(container.dispose);
  }

  AssistantViewModel juju() => container.read(assistantProvider.notifier);
  AssistantTalking talk() =>
      container.read(assistantProvider) as AssistantTalking;

  test('parar solta a tela na hora, fecha a conexão, avisa o servidor, e a '
      'resposta atrasada não entra', () async {
    open(
      const [AssistantAnswered('Atrasada.'), AssistantAnswered('Nova.')],
      pieces: const ['Sobram dez reais.'],
    );
    assistant.hold();
    final asking = juju().ask('Quanto sobra?');
    await pumpEventQueue();
    expect(talk().partial, 'Sobram dez reais.');

    await juju().stop();
    expect(talk().isWaiting, isFalse);
    expect(talk().exchanges.single.$1, 'Quanto sobra?');
    final stopped = talk().lastReply! as AssistantStopped;
    expect(stopped.partial, 'Sobram dez reais.');
    expect(assistant.cancels, 1);
    expect(assistant.stopped, [assistant.requestIds.single]);

    assistant.release();
    await asking;
    await juju().ask('E a luz?');
    expect(talk().exchanges, hasLength(2));
    expect((talk().lastReply! as AssistantAnswered).text, 'Nova.');
  });

  test('o que já tinha sido gravado volta com o Desfazer', () async {
    open(const [AssistantAnswered('Lancei.')]);
    assistant
      ..hold()
      ..doneBeforeStop = const [
        AssistantActionDone(
          kind: 'recorded',
          id: 'ia-1',
          label: 'Padaria',
          amountCents: 5000,
        ),
      ];
    final asking = juju().ask('gastei 50 na padaria');
    await pumpEventQueue();

    await juju().stop();
    assistant.release();
    await asking;

    final stopped = talk().exchanges.single.$2 as AssistantStopped;
    expect(stopped.actions.single.id, 'ia-1');
  });

  test('sem resposta a caminho, parar não faz nada', () async {
    open(const [AssistantAnswered('Certo.')]);
    await juju().stop();
    await juju().ask('oi');
    await juju().stop();

    expect(assistant.stopped, isEmpty);
    expect(talk().lastReply, isA<AssistantAnswered>());
  });

  test('o recomeço apaga o que era da consulta; item de lista entra na '
      'linha de baixo', () async {
    assistant = ScriptedAssistant(
      const [AssistantAnswered('Faltam: - Luz')],
      pieces: const ['Vou conferir.', 'Faltam:', '- Luz', '- Água'],
      resetAfter: 1,
    )..hold();
    container = ProviderContainer(
      overrides: testOverrides(
        assistant: assistant,
        journal: MemoryLedgerJournal(),
      ),
    )..listen(assistantProvider, (_, _) {});
    addTearDown(container.dispose);

    final asking = juju().ask('o que falta?');
    await pumpEventQueue();
    expect(talk().partial, 'Faltam:\n- Luz\n- Água');
    assistant.release();
    await asking;
  });

  test('perguntar de novo repete o pedido inteiro, com o mesmo '
      'identificador; pergunta nova ganha outro', () async {
    open(const [AssistantFailed(ErrorCode.net01), AssistantAnswered('Certo.')]);
    await juju().ask('gastei 50 na padaria', byVoice: true, voiceTalk: true);
    await juju().retry();
    await juju().ask('gastei 50 na padaria');

    expect(assistant.voices, [isTrue, isTrue, isFalse]);
    final [first, again, other] = assistant.requestIds;
    expect(first, isNotNull);
    expect(again, first);
    expect(other, isNot(first));
    expect(talk().exchanges, hasLength(2));
  });
}
