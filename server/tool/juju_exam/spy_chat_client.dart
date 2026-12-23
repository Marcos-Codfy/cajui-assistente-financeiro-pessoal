import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';

/// O cliente de verdade, anotando que ferramentas a IA pediu e quantos
/// tokens gastou.
final class SpyChatClient extends ChatClient {
  /// Cria o observador de [inner]. Com [spoken], usa o modelo da voz.
  new(this.inner, {this.spoken = false});

  /// Quem fala com a IA.
  final ChatClient inner;

  /// Se a prova é da resposta falada.
  final bool spoken;

  /// As ferramentas pedidas.
  final Set<String> tools = {};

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
    spoken
        ? await inner.converseStreaming(
            messages: messages,
            maxTokens: maxTokens,
            tools: tools,
            onText: (_) {},
            quick: true,
          )
        : await inner.converse(
            messages: messages,
            maxTokens: maxTokens,
            tools: tools,
            json: json,
          ),
  );

  ChatReply _noted(ChatReply reply) {
    tools.addAll([for (final call in reply.toolCalls) call.name]);
    prompt += reply.promptTokens;
    completion += reply.completionTokens;
    return reply;
  }
}
