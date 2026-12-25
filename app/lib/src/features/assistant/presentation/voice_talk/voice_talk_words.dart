import 'package:api_contract/api_contract.dart';
import 'package:cajui/src/core/errors/error_texts.g.dart';
import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/presentation/assistant/widgets/assistant_reply_view.dart';
import 'package:cajui/src/features/assistant/presentation/voice_talk/voice_talk_state.dart';
import 'package:design_system/design_system.dart';

/// O que a tela de conversa por voz diz de cada estado: o nome do estado,
/// a dica do que fazer e o jeito do orbe.
extension VoiceTalkWords on VoiceTalkState {
  /// O estado em uma palavra, ao lado dos pontos que respiram.
  String get label => switch (this) {
    VoiceTalkStarting() => 'Abrindo',
    VoiceTalkListening() => 'Ouvindo',
    VoiceTalkThinking() => 'Pensando',
    VoiceTalkSpeaking() => 'Falando',
    VoiceTalkPaused() || VoiceTalkDenied() || VoiceTalkEnded() => 'Pausada',
  };

  /// A dica embaixo da legenda.
  String get hint => switch (this) {
    VoiceTalkListening() => 'Pode falar',
    VoiceTalkThinking() ||
    VoiceTalkSpeaking() => 'Toque no orbe para interromper',
    VoiceTalkPaused() => 'Toque no orbe para continuar',
    _ => '',
  };

  /// A pausa por um problema, com o texto do catálogo; a última pergunta e a
  /// última resposta continuam na legenda.
  VoiceTalkPaused pausedOn(ErrorCode code) => VoiceTalkPaused(
    problem: ErrorTexts.of(code).message,
    question: question,
    reply: reply,
  );

  /// O jeito do orbe.
  CajuiVoiceMood get mood => switch (this) {
    VoiceTalkListening() => CajuiVoiceMood.listening,
    VoiceTalkThinking() => CajuiVoiceMood.thinking,
    VoiceTalkSpeaking() => CajuiVoiceMood.speaking,
    _ => CajuiVoiceMood.idle,
  };

  /// O volume que o orbe acompanha: a voz de quem fala, ouvindo; a dela,
  /// falando (BL-143). Sem a medida, o orbe imita uma voz sozinho.
  double get level => switch (this) {
    VoiceTalkListening(:final level) => level,
    VoiceTalkSpeaking(:final level) => level,
    _ => 0,
  };

  /// O que a legenda mostra em letra grande: o que está sendo ouvido, ou a
  /// última pergunta.
  String get spoken => switch (this) {
    VoiceTalkListening(:final heard) when heard.isNotEmpty => heard,
    VoiceTalkListening() => '',
    _ => question ?? '',
  };

  /// O que vai embaixo, menor: o problema, a frase que ela está dizendo
  /// agora (BL-143), ou a resposta sem a marcação de negrito.
  String get answer => switch (this) {
    VoiceTalkPaused(:final problem?) => problem,
    VoiceTalkSpeaking(:final saying?) => saying,
    VoiceTalkListening(:final heard) when heard.isNotEmpty => '',
    _ => (reply ?? '').replaceAll('*', ''),
  };
}

/// Por que a resposta não veio, na frase da conversa.
extension AssistantFailedWords on AssistantFailed {
  /// A frase do catálogo.
  String get inWords => AssistantReplyView.textOf(
    code,
    retryAfterSeconds: retryAfterSeconds,
  ).message;
}
