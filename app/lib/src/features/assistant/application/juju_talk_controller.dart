import 'dart:async';

import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa falada: se a voz está no aparelho, qual resposta está sendo
/// falada agora e quantas vezes o microfone já foi reaberto sozinho.
typedef JujuTalk = ({bool ready, int? speaking, int listenAgain});

/// A Juju falando na conversa (BL-135, rodada de UX de 06/12/2026).
///
/// Quem pergunta falando recebe a resposta falada, sem ligar nada; quem
/// digita só ouve se ligou "Juju fala as respostas". A resposta automática
/// é a versão curta, para o ouvido (`SpokenText.forEar`); o alto-falante da
/// mensagem lê a resposta inteira. Na conversa contínua, quando a fala de
/// uma pergunta falada termina, `listenAgain` anda, e o campo de
/// pergunta abre o microfone de novo.
class JujuTalkController extends Notifier<JujuTalk> {
  StreamSubscription<bool>? _events;
  bool _reopen = false;

  @override
  JujuTalk build() {
    final voice = ref.watch(jujuVoiceProvider);
    _events = voice.speaking.listen(_onSpeaking);
    ref.onDispose(() => _events?.cancel());
    unawaited(refresh());
    return (ready: false, speaking: null, listenAgain: 0);
  }

  /// Pergunta de novo se a voz está no aparelho. Quando ela acaba de ficar
  /// pronta, já carrega o modelo: a primeira resposta sai sem espera.
  Future<void> refresh() async {
    final status = await ref.read(jujuVoiceProvider).status();
    if (!ref.mounted) return;
    final ready = status.state == JujuVoiceState.ready;
    final turnedReady = ready && !state.ready;
    _set(ready: ready);
    if (turnedReady) await warm();
  }

  /// Carrega a voz, se ela está no aparelho. Chamado quando a conversa
  /// aparece e quando o app volta para a frente.
  Future<void> warm() async {
    if (state.ready) await ref.read(jujuVoiceProvider).warm();
  }

  /// A resposta [index] chegou: fala a versão curta, se for o caso.
  Future<void> answered(
    int index,
    AssistantReply reply, {
    required bool byVoice,
  }) async {
    final prefs = ref.read(jujuVoicePrefsProvider);
    if (reply is! AssistantAnswered || !(byVoice || prefs.always)) return;
    await refresh();
    if (!ref.mounted || !state.ready) return;
    _reopen = byVoice && prefs.handsFree;
    await _say(index, SpokenText.forEar(reply.text));
  }

  /// O alto-falante da resposta [index]: fala ela inteira, ou cala se ela
  /// já está sendo falada.
  Future<void> toggle(int index, String text) async {
    if (state.speaking == index) {
      await stop();
      return;
    }
    _reopen = false;
    await _say(index, SpokenText.of(text));
  }

  /// Cala a Juju. Calada, a conversa contínua não reabre o microfone.
  Future<void> stop() async {
    _reopen = false;
    if (state.speaking == null) return;
    _set(speaking: null);
    await ref.read(jujuVoiceProvider).stop();
  }

  Future<void> _say(int index, String text) async {
    if (text.isEmpty) return;
    _set(speaking: index);
    final speed = ref.read(jujuVoicePrefsProvider.notifier).speed;
    await ref.read(jujuVoiceProvider).speak(text, speed: speed);
  }

  void _onSpeaking(bool speaking) {
    if (speaking || !ref.mounted) return;
    final again = _reopen;
    _reopen = false;
    _set(speaking: null, listenAgain: state.listenAgain + (again ? 1 : 0));
  }

  void _set({bool? ready, Object? speaking = _keep, int? listenAgain}) {
    state = (
      ready: ready ?? state.ready,
      speaking: identical(speaking, _keep) ? state.speaking : speaking as int?,
      listenAgain: listenAgain ?? state.listenAgain,
    );
  }

  static const _keep = Object();
}

/// A conversa falada.
final jujuTalkProvider = NotifierProvider<JujuTalkController, JujuTalk>(
  JujuTalkController.new,
);
