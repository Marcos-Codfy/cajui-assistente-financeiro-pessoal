import 'package:cajui/src/features/assistant/application/assistant_action_done.dart';
import 'package:cajui/src/features/assistant/application/assistant_proposal.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_view_model.dart';
import 'package:cajui/src/features/ledger/application/ledger_controller.dart';
import 'package:cajui/src/features/ledger/application/registry_service.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ear.dart';
import '../../support/fake_voice.dart';
import '../../support/memory_ledger_journal.dart';
import '../../support/scripted_assistant.dart';
import '../../support/test_scope.dart';

/// O cadastro pela conversa por voz e o Desfazer dele, e o saldo respondido
/// sem sair do celular.
void main() {
  late FakeEar ear;
  late FakeVoice voice;
  late ScriptedAssistant assistant;
  late ProviderContainer container;

  setUp(() async {
    ear = FakeEar();
    voice = FakeVoice();
    assistant = ScriptedAssistant(const [
      AssistantAnswered(
        'Posso guardar?',
        proposals: [
          AssistantProposal(
            id: 'p-1',
            title: 'Cartão novo',
            lines: [],
            action: 'guardar',
          ),
        ],
      ),
      AssistantAnswered('Guardei.'),
    ]);
    container = ProviderContainer(
      overrides: [
        ...testOverrides(assistant: assistant, journal: MemoryLedgerJournal()),
        voiceListenerProvider.overrideWithValue(ear),
        jujuVoiceProvider.overrideWithValue(voice),
      ],
    )..listen(voiceTalkProvider, (_, _) {});
    await container.read(ledgerProvider.future);
    await container.read(jujuTalkProvider.notifier).refresh();
    await container.read(voiceTalkProvider.notifier).start();
  });
  tearDown(() => container.dispose());

  test('RN-1170 · o botão cala a pergunta e responde àquela proposta, sem '
      'abrir o microfone no meio', () async {
    ear.say(const HeardFinal('cadastra o cartão Arara'));
    await pumpEventQueue();
    final listens = ear.listens;

    await container
        .read(voiceTalkProvider.notifier)
        .touch(
          (chat, index) => chat.settle(index, 'p-1', 'Sim', byVoice: true),
        );
    await pumpEventQueue();

    expect(assistant.proposalIds, [null, 'p-1']);
    expect(container.read(voiceTalkProvider), isA<VoiceTalkSpeaking>());
    expect(container.read(voiceTalkProvider).reply, 'Guardei.');
    expect(ear.listens, listens);
  });

  test('RN-1177 · saldo por voz: ela fala o número sem perguntar ao '
      'servidor', () async {
    ear.say(const HeardFinal('Qual o meu saldo?'));
    await pumpEventQueue();

    expect(assistant.asked, isEmpty);
    expect(voice.spoken.single, startsWith('Seu saldo'));

    voice.finish();
    await pumpEventQueue();
    expect(container.read(voiceTalkProvider), isA<VoiceTalkListening>());
  });

  test('RN-1173 · desfazer na conversa: o cartão criado sai e o apagado '
      'volta', () async {
    Set<String> retired() =>
        container.read(ledgerProvider).value!.money.retiredCardIds;
    AssistantActionDone action(String kind) =>
        AssistantActionDone(kind: kind, id: 'c1', label: 'x', amountCents: 0);
    final chat = container.read(assistantProvider.notifier);

    expect(await chat.undo(action('cardSaved')), isTrue);
    expect(retired(), {'c1'});

    await container
        .read(registryServiceProvider)
        .retire(RetiredKind.card, 'c1');
    expect(await chat.undo(action('cardRemoved')), isTrue);
    expect(retired(), isEmpty);
  });
}
