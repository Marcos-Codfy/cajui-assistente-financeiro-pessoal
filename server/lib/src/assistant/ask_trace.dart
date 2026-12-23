import 'dart:convert';

import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/assistant/assistant_service.dart';

/// As medidas de uma pergunta, para saber onde o tempo vai.
///
/// O registro de acesso mede só a abertura da resposta aos pedaços, que é
/// imediata. Aqui ficam o primeiro byte da IA, a primeira frase liberada e o
/// total. Só números e o nome do modelo: nem pergunta, nem resposta, nem
/// valor (RNF-SEC-12).
final class AskTrace {
  /// Começa a contar. [voice] diz se veio da conversa por voz, e [stream],
  /// se a resposta vai aos pedaços.
  new({required this.voice, required this.stream});

  /// Se a pergunta veio da conversa por voz.
  final bool voice;

  /// Se a resposta vai aos pedaços.
  final bool stream;

  final _watch = Stopwatch()..start();
  int? _firstByteMs;
  int? _firstSentenceMs;
  int _toolRounds = 0;
  int _promptTokens = 0;
  int _completionTokens = 0;
  int? _cachedTokens;
  String? _model;

  /// Quanto passou desde que a pergunta chegou.
  Duration get elapsed => _watch.elapsed;

  /// A IA respondeu uma rodada, pedida em [askedAt].
  void replied(ChatReply reply, {required Duration askedAt}) {
    if (reply.firstByte case final wait?) {
      _firstByteMs ??= (askedAt + wait).inMilliseconds;
    }
    if (reply.wantsTools) _toolRounds++;
    if (reply.cachedTokens case final cached?) {
      _cachedTokens = (_cachedTokens ?? 0) + cached;
    }
    _promptTokens += reply.promptTokens;
    _completionTokens += reply.completionTokens;
    _model = reply.model ?? _model;
  }

  /// Uma frase conferida saiu para o aparelho; só a primeira conta.
  void sentence() => _firstSentenceMs ??= elapsed.inMilliseconds;

  /// A linha do registro da pergunta [ref], que terminou em [outcome].
  String line(String ref, AssistantOutcome outcome) => jsonEncode({
    'at': DateTime.now().toUtc().toIso8601String(),
    'ref': ref,
    'event': 'ask',
    'model': _model,
    'voice': voice,
    'stream': stream,
    'firstByteMs': _firstByteMs,
    'firstSentenceMs': _firstSentenceMs,
    'totalMs': elapsed.inMilliseconds,
    'toolRounds': _toolRounds,
    'promptTokens': _promptTokens,
    'cachedTokens': _cachedTokens,
    'completionTokens': _completionTokens,
    'result': _resultOf(outcome),
  });

  static String _resultOf(AssistantOutcome outcome) {
    if (outcome.error case final error?) return error.code;
    final answer = outcome.answer;
    if (answer == null) return 'cancelled';
    return answer.isFallback ? 'fallback' : 'answered';
  }
}
