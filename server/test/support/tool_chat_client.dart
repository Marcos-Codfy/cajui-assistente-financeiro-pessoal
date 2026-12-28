import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/chat_unavailable.dart';

/// Um "modelo" que sabe pedir ferramentas: devolve as respostas de [replies]
/// na ordem, uma por chamada — a última se repete —, e guarda cada conversa
/// e cada lista de ferramentas oferecida, para o teste conferir o que o
/// servidor mandou e o que ele fez com o resultado.
final class ToolChatClient extends ChatClient {
  /// Cria o cliente com as respostas [replies]. Com [failWith], toda
  /// chamada falha como a IA fora do ar.
  new(this.replies, {this.failWith = false, this.failures = const {}});

  /// As chamadas que falham, pela ordem, e como.
  final Map<int, ChatUnavailable> failures;

  /// Se toda chamada falha.
  final bool failWith;

  /// As respostas, na ordem em que saem.
  final List<ChatReply> replies;

  /// As conversas recebidas, uma por chamada, como foram enviadas.
  final List<List<ChatMessage>> conversations = [];

  /// As ferramentas oferecidas em cada chamada.
  final List<List<ChatTool>> offered = [];

  /// Se cada chamada pediu a resposta em JSON.
  final List<bool> jsonModes = [];

  /// Se cada chamada aos pedaços pediu o modelo rápido da resposta falada.
  final List<bool> quickModes = [];

  @override
  Future<ChatReply> converseStreaming({
    required List<ChatMessage> messages,
    required int maxTokens,
    required void Function(String text) onText,
    List<ChatTool> tools = const [],
    bool quick = false,
  }) {
    quickModes.add(quick);
    return super.converseStreaming(
      messages: messages,
      maxTokens: maxTokens,
      onText: onText,
      tools: tools,
    );
  }

  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) => converse(
    messages: [ChatMessage.system(system), ChatMessage.user(user)],
    maxTokens: maxTokens,
  );

  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) async {
    conversations.add(List.of(messages));
    offered.add(tools);
    jsonModes.add(json);
    if (failWith) throw const ChatUnavailable();
    final index = conversations.length - 1;
    if (failures[index] case final failure?) throw failure;
    return index < replies.length ? replies[index] : replies.last;
  }
}
