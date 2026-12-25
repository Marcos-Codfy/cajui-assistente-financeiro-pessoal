import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/barge_in_guard.dart';
import 'package:cajui/src/features/assistant/application/book_delivery.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/patient_ear.dart';
import 'package:cajui/src/features/assistant/application/thinking_filler.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa por voz com a Juju (06/12/2026): ouvir, perguntar, ouvir a
/// resposta e voltar a ouvir, sem tocar na tela.
///
/// Não tem conversa própria: a pergunta e a resposta ficam na conversa
/// escrita, com o "Desfazer". Aqui só se decide de quem é a vez.
class VoiceTalkViewModel extends Notifier<VoiceTalkState> {
  late PatientEar _ear;
  late BargeInGuard _guard;
  final _filler = ThinkingFiller();
  int _silences = 0;

  /// As frases da resposta da vez que chegaram aos pedaços (BL-138): a
  /// frase de número tal que começa a tocar é esta (BL-143).
  final _heard = <String>[];

  /// Quantas perguntas saíram: resposta antiga não mexe na nova.
  int _asks = 0;

  /// Guardado na criação: ao fechar a tela, o `ref` já não pode ler nada,
  /// e é justo aí que o microfone precisa ser solto.
  late VoiceListener _listener;

  /// Quantas escutas seguidas sem ninguém falar encerram a conversa: o
  /// microfone aberto à toa gasta bateria.
  static const maxSilences = 2;

  @override
  VoiceTalkState build() {
    _listener = ref.read(voiceListenerProvider);
    _ear = PatientEar(_listener, _onHeard);
    _guard = BargeInGuard(
      _listener,
      isAllowed: () => ref.read(jujuVoicePrefsProvider).bargeIn,
    );
    final voice = ref.read(jujuVoiceProvider);
    listenSelf((_, now) {
      if (now is! VoiceTalkSpeaking) _guard.release();
    });
    ref
      ..onDispose(voice.level.listen(_onVoiceLevel).cancel)
      ..onDispose(voice.sentence.listen(_onSentence).cancel)
      ..onDispose(_listener.barged.listen((_) => _onBarged()).cancel)
      ..onDispose(_release)
      ..listen<int?>(
        jujuTalkProvider.select((talk) => talk.speaking),
        _onSpeaking,
      );
    return const VoiceTalkStarting();
  }

  /// Abre a conversa: pede o microfone, deixa a tela acesa e começa a
  /// ouvir.
  Future<void> start() async {
    state = const VoiceTalkStarting();
    // A voz começa a carregar já, enquanto a pessoa responde ao pedido do
    // microfone: a primeira resposta sai sem a espera de carregar (BL-140).
    unawaited(ref.read(jujuTalkProvider.notifier).warm());
    if (!await _listener.askPermission()) {
      if (ref.mounted) state = const VoiceTalkDenied();
      return;
    }
    if (!ref.mounted) return;
    unawaited(_listener.keepAwake(on: true));
    _listen();
  }

  /// O botão da proposta. A vez passa antes de calar, como em [interrupt].
  Future<void> answer(String text, {required String proposalId}) async {
    state = VoiceTalkThinking(question: text);
    await _quiet();
    if (ref.mounted) await _ask(text, proposalId: proposalId);
  }

  /// O toque no orbe: falando ou pensando, larga aquela pergunta e passa a
  /// ouvir; ouvindo, esquece o que entendeu e ouve do começo; parada, volta
  /// a ouvir.
  Future<void> interrupt() async {
    switch (state) {
      case VoiceTalkSpeaking() || VoiceTalkThinking():
        // O que ainda chegar da pergunta largada é de uma vez vencida.
        _asks++;
        _filler.cancel();
        // A vez passa antes de calar: calar avisa "terminou de falar", e
        // com a fala ainda na vez o microfone abria duas vezes.
        _listen();
        unawaited(ref.read(assistantProvider.notifier).stop());
        await ref.read(jujuTalkProvider.notifier).stop();
      case VoiceTalkListening() || VoiceTalkPaused():
        _listen();
      case _:
        return;
    }
  }

  /// Alguém falou por cima dela. Fora da fala, o aviso é eco atrasado.
  void _onBarged() =>
      state is VoiceTalkSpeaking ? unawaited(interrupt()) : null;

  /// Para tudo e espera a pessoa pedir para continuar.
  Future<void> pause() async {
    await _quiet();
    if (!ref.mounted) return;
    final current = state;
    if (current is VoiceTalkEnded || current is VoiceTalkDenied) return;
    state = VoiceTalkPaused(question: current.question, reply: current.reply);
  }

  /// Volta a ouvir depois da pausa.
  void resume() {
    _silences = 0;
    _listen();
  }

  /// Encerra a conversa; a tela fecha.
  Future<void> end({bool bySilence = false}) async {
    await _quiet();
    unawaited(_listener.keepAwake(on: false));
    if (ref.mounted) state = VoiceTalkEnded(bySilence: bySilence);
  }

  void _listen() => _listenAfter(state.reply);

  /// Abre o microfone com a resposta [reply] ainda na legenda. O que falta
  /// subir do livro já vai subindo enquanto a pessoa fala: a pergunta sai
  /// sem esperar.
  void _listenAfter(String? reply) {
    state = VoiceTalkListening(question: state.question, reply: reply);
    _ear.listen();
    ref.read(bookDeliveryProvider).start();
  }

  void _onHeard(HeardEvent event) {
    final current = state;
    if (current is! VoiceTalkListening) return;
    switch (event) {
      case HeardLevel(:final level):
        state = current.copyWith(level: level);
      case HeardPartial(:final text):
        state = current.copyWith(heard: text);
      case HeardFinal(:final text):
        _silences = 0;
        unawaited(_ask(text));
      case HeardNothing():
        _heardNothing();
      case HeardFailed():
        state = current.pausedOn(ErrorCode.voice02);
    }
  }

  /// Quem nunca foi ouvido não desistiu: a tela diz, em vez de fechar calada.
  void _heardNothing() {
    if (++_silences < maxSilences) return _listen();
    if (_asks > 0) return unawaited(end(bySilence: true));
    state = state.pausedOn(ErrorCode.voice03);
  }

  Future<void> _ask(String question, {String? proposalId}) async {
    final mine = ++_asks;
    state = VoiceTalkThinking(question: question);
    _heard.clear();
    final assistant = ref.read(assistantProvider.notifier);
    // A resposta de uma pergunta anterior pode estar a caminho, como depois
    // de uma pausa: a nova toma o lugar dela.
    unawaited(assistant.stop());
    _filler.arm((phrase) => _fill(mine, phrase));
    await assistant.ask(
      question,
      byVoice: true,
      voiceTalk: true,
      proposalId: proposalId,
      onPiece: (piece) {
        if (mine == _asks) _onPiece(question, _heard..add(piece));
      },
    );
    if (mine == _asks) _filler.cancel();
    // Falando aos pedaços, a resposta inteira ainda chega com ela falando.
    // Uma pergunta mais nova tomou a vez: esta resposta fica só na conversa
    // escrita.
    if (!ref.mounted || mine != _asks) return;
    final waiting = state is VoiceTalkThinking || state is VoiceTalkSpeaking;
    if (!waiting) return;
    _onReply(question);
  }

  /// A primeira frase está demorando: ela diz que ouviu. A frase não entra
  /// na conversa, e a resposta sai logo depois dela, na mesma fala.
  void _fill(int mine, String phrase) {
    if (!ref.mounted || mine != _asks || state is! VoiceTalkThinking) return;
    final index = _written.exchanges.length;
    unawaited(ref.read(jujuTalkProvider.notifier).fill(index, phrase));
  }

  /// A resposta inteira chegou: a vez fica com ela, volta para a pessoa, ou
  /// a conversa pausa no problema.
  void _onReply(String question) {
    switch (_written.lastReply) {
      case AssistantAnswered(:final text) when ref.read(jujuTalkProvider).ready:
        _speak(question, text);
      case AssistantAnswered(:final text):
        // Sem a voz no aparelho, a resposta fica escrita e a vez volta.
        state = VoiceTalkThinking(question: question);
        _listenAfter(text);
      case AssistantFailed(:final code, :final retryAfterSeconds):
        state = VoiceTalkPaused(
          problem: AssistantReplyView.textOf(
            code,
            retryAfterSeconds: retryAfterSeconds,
          ).message,
          question: question,
        );
      case AssistantStopped() || null:
        state = VoiceTalkPaused(question: question);
    }
  }

  /// Chegou mais uma frase da resposta (BL-138): com a voz no aparelho, a
  /// Juju já está falando, e a legenda mostra o que chegou até agora.
  void _onPiece(String question, List<String> heard) {
    _filler.cancel();
    if (!ref.mounted || !ref.read(jujuTalkProvider).ready) return;
    if (state is VoiceTalkSpeaking || state is VoiceTalkThinking) {
      _speak(question, heard.join(' '));
    }
  }

  void _speak(String question, String reply) => state = switch (state) {
    final VoiceTalkSpeaking speaking => speaking.copyWith(reply: reply),
    _ => VoiceTalkSpeaking(question: question, reply: reply),
  };

  /// O volume da voz dela, para o orbe (BL-143); o primeiro som liga a
  /// escuta por cima da fala, se ela está ligada em Ajustes.
  void _onVoiceLevel(double level) {
    if (state case final VoiceTalkSpeaking speaking) {
      state = speaking.copyWith(level: level);
      _guard.sounded(level);
    }
  }

  /// Começou a tocar a frase [index]: a legenda mostra ela (BL-143).
  void _onSentence(int index) {
    // A frase vem do que foi de fato para a voz: as que chegaram e não
    // foram faladas não contam (revisão de 07/12/2026).
    final text = ref.read(jujuTalkProvider.notifier).voiced(index);
    if (state case final VoiceTalkSpeaking speaking when text != null) {
      state = speaking.copyWith(saying: text);
    }
  }

  /// A conversa escrita, onde a pergunta e a resposta ficam.
  AssistantTalking get _written => switch (ref.read(assistantProvider)) {
    final AssistantTalking talking => talking,
  };

  /// A Juju terminou de falar (ou foi calada): a vez volta para a pessoa.
  void _onSpeaking(int? before, int? now) {
    if (before == null || now != null) return;
    if (state is VoiceTalkSpeaking) _listen();
  }

  Future<void> _quiet() async {
    _filler.cancel();
    await _ear.stop();
    if (!ref.mounted) return;
    await ref.read(jujuTalkProvider.notifier).stop();
  }

  void _release() {
    _guard.release();
    _filler.cancel();
    unawaited(_ear.stop());
    unawaited(_listener.keepAwake(on: false));
  }
}

/// A conversa por voz. Nasce a cada vez que a tela abre.
final NotifierProvider<VoiceTalkViewModel, VoiceTalkState> voiceTalkProvider =
    NotifierProvider.autoDispose<VoiceTalkViewModel, VoiceTalkState>(
      VoiceTalkViewModel.new,
    );
