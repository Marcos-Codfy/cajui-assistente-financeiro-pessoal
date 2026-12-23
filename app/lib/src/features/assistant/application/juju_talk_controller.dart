import 'dart:async';

import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa falada: se a voz está no aparelho e qual resposta está sendo
/// falada agora.
typedef JujuTalk = ({bool ready, int? speaking});

/// A Juju falando na conversa (BL-135, rodada de UX de 06/12/2026).
///
/// Quem pergunta falando recebe a resposta falada, sem ligar nada; quem
/// digita só ouve se ligou "Juju fala as respostas". A resposta automática
/// é a versão curta, para o ouvido (`SpokenText.forEar`); o alto-falante da
/// mensagem lê a resposta inteira. A conversa contínua é a tela de
/// conversa por voz (`VoiceTalkViewModel`), que reabre o microfone quando
/// a fala termina.
class JujuTalkController extends Notifier<JujuTalk> {
  StreamSubscription<bool>? _events;

  /// A resposta que está sendo falada aos pedaços, e as frases dela que já
  /// foram para a voz (BL-138).
  int? _streaming;
  final _said = <String>[];
  bool _listed = false;

  /// Quantas vezes a Juju foi calada. A resposta que estava a caminho
  /// quando ela foi calada vem de uma vez vencida, e não fala mais: sem
  /// isso, calar no meio da resposta aos pedaços não calava — a frase
  /// seguinte abria outra fala (revisão de 07/12/2026).
  int _epoch = 0;

  /// O que foi para a voz na fala de agora, na ordem: a legenda mostra o
  /// texto de número tal que começa a tocar (BL-143).
  final _voiced = <String>[];

  /// A vez de agora: quem pergunta guarda e devolve em [piece], [forget] e
  /// [answered].
  int get epoch => _epoch;

  /// O texto de número [index] da fala de agora, ou `null`.
  String? voiced(int index) => index < _voiced.length ? _voiced[index] : null;

  /// Se a fala aos pedaços já foi aberta: depois de [forget] as frases
  /// contam do zero, mas entram no fim da mesma fala.
  bool _open = false;

  @override
  JujuTalk build() {
    final voice = ref.watch(jujuVoiceProvider);
    _events = voice.speaking.listen(_onSpeaking);
    ref.onDispose(() => _events?.cancel());
    unawaited(refresh());
    return (ready: false, speaking: null);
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

  /// Uma frase da resposta [index] chegou antes dela inteira (BL-138): a
  /// primeira abre a fala, as seguintes entram no fim dela. Como na versão
  /// curta, só as primeiras [SpokenText.earSentences] frases são faladas, e
  /// a lista encerra a parte falada.
  Future<void> piece(
    int index,
    String text, {
    required bool byVoice,
    int? epoch,
  }) async {
    if (_stale(epoch) || !_speaks(byVoice: byVoice) || !state.ready) return;
    if (_streaming != index) _restart(index);
    if (_listed || _said.length >= SpokenText.earSentences) return;
    if (SpokenText.startsList(text)) {
      _listed = true;
      return;
    }
    final spoken = SpokenText.of(text);
    if (spoken.isEmpty) return;
    _said.add(text);
    _voiced.add(text);
    final voice = ref.read(jujuVoiceProvider);
    if (_open) {
      await voice.append(spoken);
      return;
    }
    _open = true;
    _set(speaking: index);
    final speed = ref.read(jujuVoicePrefsProvider.notifier).speed;
    await voice.speak(spoken, speed: speed, open: true);
  }

  /// A reação curta de quem está pensando ("Deixa eu ver."): abre a fala da
  /// resposta [index] antes de ela chegar, e as frases dela entram depois,
  /// na mesma fila. Se alguma já chegou, não diz nada.
  Future<void> fill(int index, String phrase) async {
    if (!state.ready || state.speaking != null) return;
    _restart(index);
    _open = true;
    _voiced.add(phrase);
    _set(speaking: index);
    final speed = ref.read(jujuVoicePrefsProvider.notifier).speed;
    await ref.read(jujuVoiceProvider).speak(phrase, speed: speed, open: true);
  }

  /// As frases já ditas da resposta [index] eram de uma rodada em que a IA
  /// foi consultar os lançamentos ("Vou conferir."): a fala continua aberta,
  /// e a resposta de verdade conta do zero — ganha as suas duas frases e o
  /// resto da versão curta no fim (revisão de 07/12/2026).
  void forget(int index, {int? epoch}) {
    if (_stale(epoch) || _streaming != index) return;
    _said.clear();
    _listed = false;
  }

  bool _stale(int? epoch) => epoch != null && epoch != _epoch;

  void _restart(int index) {
    _streaming = index;
    _voiced.clear();
    _said.clear();
    _listed = false;
    _open = false;
  }

  bool _speaks({required bool byVoice}) =>
      byVoice || ref.read(jujuVoicePrefsProvider).always;

  /// A resposta [index] chegou: fala a versão curta, se for o caso. Se ela
  /// já começou a ser falada aos pedaços, só completa o que falta e fecha a
  /// fala.
  Future<void> answered(
    int index,
    AssistantReply reply, {
    required bool byVoice,
    int? epoch,
  }) async {
    if (_stale(epoch)) return;
    if (_streaming == index && _open) {
      await _finish(reply);
      return;
    }
    if (reply is! AssistantAnswered || !_speaks(byVoice: byVoice)) return;
    await refresh();
    if (!ref.mounted || !state.ready) return;
    await _say(index, SpokenText.forEar(reply.text));
  }

  /// O fim da fala aos pedaços: o que falta da versão curta entra no fim, e
  /// a fala fecha. Resposta que mudou no caminho, ou que falhou, só fecha:
  /// o que já se ouviu fica.
  Future<void> _finish(AssistantReply reply) async {
    final said = List.of(_said);
    _streaming = null;
    _said.clear();
    final voice = ref.read(jujuVoiceProvider);
    final rest = reply is AssistantAnswered
        ? SpokenText.restForEar(reply.text, said)
        : null;
    if (rest != null && rest.isNotEmpty) {
      _voiced.add(rest);
      await voice.append(rest);
    }
    await voice.close();
  }

  /// O alto-falante da resposta [index]: fala ela inteira, ou cala se ela
  /// já está sendo falada.
  Future<void> toggle(int index, String text) async {
    if (state.speaking == index) {
      await stop();
      return;
    }
    await _say(index, SpokenText.of(text));
  }

  /// Cala a Juju.
  Future<void> stop() async {
    _epoch++;
    _streaming = null;
    _said.clear();
    if (state.speaking == null) return;
    _set(speaking: null);
    await ref.read(jujuVoiceProvider).stop();
  }

  Future<void> _say(int index, String text) async {
    if (text.isEmpty) return;
    _voiced
      ..clear()
      ..add(text);
    _set(speaking: index);
    final speed = ref.read(jujuVoicePrefsProvider.notifier).speed;
    await ref.read(jujuVoiceProvider).speak(text, speed: speed);
  }

  void _onSpeaking(bool speaking) {
    if (speaking || !ref.mounted) return;
    _set(speaking: null);
  }

  void _set({bool? ready, Object? speaking = _keep}) {
    state = (
      ready: ready ?? state.ready,
      speaking: identical(speaking, _keep) ? state.speaking : speaking as int?,
    );
  }

  static const _keep = Object();
}

/// A conversa falada.
final jujuTalkProvider = NotifierProvider<JujuTalkController, JujuTalk>(
  JujuTalkController.new,
);
