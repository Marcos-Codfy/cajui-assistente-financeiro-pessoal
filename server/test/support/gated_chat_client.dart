import 'dart:async';

import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_tool.dart';

/// Um "modelo" que só responde quando o teste solta: cada chamada pega a
/// próxima resposta de [replies] e espera o seu [release].
final class GatedChatClient extends ChatClient {
  /// Cria o cliente com as respostas [replies], uma por chamada.
  new(this.replies);

  /// As respostas, na ordem em que saem.
  final List<ChatReply> replies;

  final _gates = <Completer<void>>[];

  /// Quantas chamadas chegaram.
  int get calls => _gates.length;

  /// Solta a chamada de número [index].
  void release(int index) => _gates[index].complete();

  /// Espera chegarem [count] chamadas.
  Future<void> reached(int count) async {
    for (var i = 0; i < 500 && calls < count; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    if (calls < count) throw StateError('só $calls chamada(s) chegaram');
  }

  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) => converse(messages: [ChatMessage.user(user)], maxTokens: maxTokens);

  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) async {
    final index = calls;
    final gate = Completer<void>();
    _gates.add(gate);
    await gate.future;
    return replies[index];
  }
}
