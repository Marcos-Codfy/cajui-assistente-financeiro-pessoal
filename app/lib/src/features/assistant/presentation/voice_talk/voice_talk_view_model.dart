import 'dart:async';

import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_state.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/assistant_view_model.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A conversa por voz com a Juju (06/12/2026): ouvir, perguntar, ouvir a
/// resposta e voltar a ouvir, sem tocar na tela.
///
/// Não tem conversa própria: a pergunta vai pelo mesmo assistente da tela
/// escrita, e a resposta fica lá, com o "Desfazer" de quem lançou. Aqui só
/// se decide de quem é a vez.
class VoiceTalkViewModel extends Notifier<VoiceTalkState> {
  StreamSubscription<HeardEvent>? _ear;
  int _silences = 0;

  /// As frases da resposta da vez que chegaram aos pedaços (BL-138): a
  /// frase de número tal que começa a tocar é esta (BL-143).
  final _heard = <String>[];

  /// Se a escuta por cima da fala está ligada (BL-141).
  bool _guarding = false;

  /// Quantas perguntas saíram: resposta antiga não mexe na tela da nova.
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
    final voice = ref.read(jujuVoiceProvider);
    final level = voice.level.listen(_onVoiceLevel);
    final sentence = voice.sentence.listen(_onSentence);
    final barged = _listener.barged.listen((_) => unawaited(interrupt()));
    listenSelf(_guard);
    ref
      ..onDispose(level.cancel)
      ..onDispose(sentence.cancel)
      ..onDispose(barged.cancel)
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

  /// O toque no orbe: falando, cala e passa a ouvir; parada, volta a
  /// ouvir. Ouvindo ou pensando, não faz nada.
  Future<void> interrupt() async {
    switch (state) {
      case VoiceTalkSpeaking():
        // A vez passa antes de calar: calar avisa "terminou de falar", e
        // com a fala ainda na vez o microfone abria duas vezes.
        _listen();
        await ref.read(jujuTalkProvider.notifier).stop();
      case VoiceTalkPaused():
        _listen();
      case _:
        return;
    }
  }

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

  void _listen() {
    unawaited(_ear?.cancel());
    final current = state;
    state = VoiceTalkListening(
      question: current.question,
      reply: current.reply,
    );
    _ear = _listener.listen().listen(_onHeard);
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
        state = VoiceTalkPaused(
          problem: ErrorTexts.of(ErrorCode.voice02).message,
          question: current.question,
          reply: current.reply,
        );
    }
  }

  void _heardNothing() {
    _silences++;
    if (_silences >= maxSilences) {
      unawaited(end(bySilence: true));
      return;
    }
    _listen();
  }

  Future<void> _ask(String question) async {
    final mine = ++_asks;
    state = VoiceTalkThinking(question: question);
    _heard.clear();
    // A resposta interrompida pode estar a caminho: a pergunta nova espera
    // ela chegar, calada, em vez de se perder (revisão de 07/12/2026).
    await ref.read(assistantProvider.notifier).idle();
    if (!ref.mounted || mine != _asks) return;
    await ref
        .read(assistantProvider.notifier)
        .ask(
          question,
          byVoice: true,
          voiceTalk: true,
          onPiece: (piece) {
            if (mine == _asks) _onPiece(question, _heard..add(piece));
          },
        );
    // Falando aos pedaços, a resposta inteira ainda chega com ela falando.
    // Uma pergunta mais nova tomou a vez: esta resposta fica só na conversa
    // escrita.
    if (!ref.mounted || mine != _asks) return;
    final waiting = state is VoiceTalkThinking || state is VoiceTalkSpeaking;
    if (!waiting) return;
    _onReply(question);
  }

  /// A resposta inteira chegou: a vez fica com ela, volta para a pessoa, ou
  /// a conversa pausa no problema.
  void _onReply(String question) {
    switch (_lastReply()) {
      case AssistantAnswered(:final text) when ref.read(jujuTalkProvider).ready:
        state = switch (state) {
          final VoiceTalkSpeaking speaking => speaking.copyWith(reply: text),
          _ => VoiceTalkSpeaking(question: question, reply: text),
        };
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
      case null:
        state = VoiceTalkPaused(question: question);
    }
  }

  /// Chegou mais uma frase da resposta (BL-138): com a voz no aparelho, a
  /// Juju já está falando, e a legenda mostra o que chegou até agora.
  void _onPiece(String question, List<String> heard) {
    if (!ref.mounted || !ref.read(jujuTalkProvider).ready) return;
    final reply = heard.join(' ');
    state = switch (state) {
      final VoiceTalkSpeaking speaking => speaking.copyWith(reply: reply),
      VoiceTalkThinking() => VoiceTalkSpeaking(
        question: question,
        reply: reply,
      ),
      final other => other,
    };
  }

  /// A escuta por cima da fala fica ligada só enquanto ela fala, e só com
  /// a escolha ligada em Ajustes (BL-141).
  /// Liga quando sai o primeiro som dela, e não quando a resposta chega: o
  /// eco mais forte é o começo da fala, e o aquecimento do lado nativo tem
  /// de cair nele (revisão de 07/12/2026).
  void _guard(VoiceTalkState? before, VoiceTalkState now) {
    if (now is VoiceTalkSpeaking || !_guarding) return;
    _guarding = false;
    unawaited(_listener.guard(on: false));
  }

  /// O volume da voz dela, para o orbe (BL-143); o primeiro som liga a
  /// escuta por cima da fala, se ela está ligada em Ajustes.
  void _onVoiceLevel(double level) {
    if (state case final VoiceTalkSpeaking speaking) {
      state = speaking.copyWith(level: level);
      if (level > 0 && !_guarding && ref.read(jujuVoicePrefsProvider).bargeIn) {
        _guarding = true;
        unawaited(_listener.guard(on: true));
      }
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

  void _listenAfter(String reply) {
    state = VoiceTalkListening(question: state.question, reply: reply);
    _ear = _listener.listen().listen(_onHeard);
  }

  /// A resposta mais recente da conversa escrita.
  AssistantReply? _lastReply() {
    final talk = ref.read(assistantProvider);
    if (talk is! AssistantTalking || talk.exchanges.isEmpty) return null;
    return talk.exchanges.last.$2;
  }

  /// A Juju terminou de falar (ou foi calada): a vez volta para a pessoa.
  void _onSpeaking(int? before, int? now) {
    if (before == null || now != null) return;
    if (state is VoiceTalkSpeaking) _listen();
  }

  Future<void> _quiet() async {
    await _ear?.cancel();
    _ear = null;
    await _listener.stop();
    if (!ref.mounted) return;
    await ref.read(jujuTalkProvider.notifier).stop();
  }

  void _release() {
    _guarding = false;
    unawaited(_listener.guard(on: false));
    unawaited(_ear?.cancel());
    unawaited(_listener.stop());
    unawaited(_listener.keepAwake(on: false));
  }
}

/// A conversa por voz. Nasce a cada vez que a tela abre.
final NotifierProvider<VoiceTalkViewModel, VoiceTalkState> voiceTalkProvider =
    NotifierProvider.autoDispose<VoiceTalkViewModel, VoiceTalkState>(
      VoiceTalkViewModel.new,
    );
