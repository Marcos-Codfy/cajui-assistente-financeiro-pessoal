import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';

/// O cliente de verdade, anotando que ferramentas a IA pediu e quantos
/// tokens gastou.
final class SpyChatClient extends ChatClient {
  /// Cria o observador de [inner].
  new(this.inner);

  /// Quem fala com a IA.
  final ChatClient inner;

  /// As ferramentas pedidas.
  final Set<String> tools = {};

  /// Os modelos que atenderam as chamadas, na ordem.
  final List<String> models = [];

  /// Os tokens enviados e recebidos.
  int prompt = 0;

  /// Os tokens recebidos.
  int completion = 0;

  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) async => _noted(
    await inner.complete(system: system, user: user, maxTokens: maxTokens),
  );

  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) async => _noted(
    await inner.converse(
      messages: messages,
      maxTokens: maxTokens,
      tools: tools,
      json: json,
    ),
  );

  @override
  Future<ChatReply> converseStreaming({
    required List<ChatMessage> messages,
    required int maxTokens,
    required void Function(String text) onText,
    List<ChatTool> tools = const [],
    bool quick = false,
  }) async => _noted(
    await inner.converseStreaming(
      messages: messages,
      maxTokens: maxTokens,
      onText: onText,
      tools: tools,
      quick: quick,
    ),
  );

  ChatReply _noted(ChatReply reply) {
    tools.addAll([for (final call in reply.toolCalls) call.name]);
    models.add((reply.model ?? '?').contains('pro') ? 'pro' : 'flash');
    prompt += reply.promptTokens;
    completion += reply.completionTokens;
    return reply;
  }
}
