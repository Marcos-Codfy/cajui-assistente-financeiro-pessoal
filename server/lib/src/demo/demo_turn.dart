import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_role.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/talk_notices.dart';
import 'package:server/src/demo/demo_catalog.dart';
import 'package:server/src/demo/demo_text.dart';

/// Uma vez da conversa, como a Juju de demonstração a enxerga: a pergunta,
/// o cadastro, os números do mês e o que as ferramentas já devolveram desde
/// a pergunta.
///
/// É o mesmo material que o modelo de verdade recebe — as mensagens que o
/// `AssistantService` monta —, lido sem modelo.
final class DemoTurn {
  new _({
    required this.question,
    required this.catalog,
    required this.today,
    required this.numbers,
    required this.results,
    required this.draws,
    required this.isVoice,
  });

  /// Lê a conversa [messages] montada pelo servidor; [draws] diz se o app
  /// de quem pergunta desenha fichas e cartões.
  factory of(List<ChatMessage> messages, {bool draws = false}) {
    final asked = messages.lastIndexWhere((m) => m.role == ChatRole.user);
    final context = _json(messages, 'Resumo do mês, em centavos: ');
    final house = _json(messages, 'Cadastro: ');
    return DemoTurn._(
      question: asked < 0 ? '' : messages[asked].content,
      catalog: DemoCatalog(house),
      today: DemoText.parseDate('${context['today'] ?? '2026-01-01'}'),
      numbers: [
        for (final number in context['numbers'] as List? ?? const [])
          if (number is Map) number.cast<String, Object?>(),
      ],
      results: _results(messages.skip(asked + 1)),
      draws: draws,
      isVoice: house['modo'] == TalkNotices.voiceMode,
    );
  }

  /// O que a pessoa escreveu.
  final String question;

  /// Categorias, cartões, salários e dívidas da casa.
  final DemoCatalog catalog;

  /// Hoje, no fuso do negócio.
  final LocalDate today;

  /// Os números do mês (`label`, `reais`, `cents`).
  final List<Map<String, Object?>> numbers;

  /// O resultado de cada ferramenta já chamada desde a pergunta.
  final Map<String, Map<String, Object?>> results;

  /// Se o app desenha a ficha: com ela, o dado que falta se escolhe com um
  /// toque, e a proposta pode sair incompleta (RN-1202).
  final bool draws;

  /// Se a pergunta veio da conversa por voz.
  final bool isVoice;

  static var _calls = 0;

  /// Pede a ferramenta [name] com [arguments].
  ChatReply call(String name, Map<String, Object?> arguments) =>
      callAll(name, [arguments]);

  /// Pede a ferramenta [name] uma vez para cada item de [batch].
  ChatReply callAll(String name, List<Map<String, Object?>> batch) => ChatReply(
    content: '',
    promptTokens: 0,
    completionTokens: 0,
    toolCalls: [
      for (final arguments in batch)
        ToolCall(id: 'demo-${++_calls}', name: name, arguments: arguments),
    ],
  );

  /// Responde com [text].
  ChatReply say(String text) =>
      ChatReply(content: text, promptTokens: 0, completionTokens: 0);

  static Map<String, Object?> _json(List<ChatMessage> messages, String head) {
    for (final message in messages) {
      if (message.role != ChatRole.system) continue;
      if (!message.content.startsWith(head)) continue;
      final decoded = jsonDecode(message.content.substring(head.length));
      if (decoded is Map) return decoded.cast<String, Object?>();
    }
    return const {};
  }

  static Map<String, Map<String, Object?>> _results(
    Iterable<ChatMessage> after,
  ) {
    final names = <String, String>{
      for (final message in after)
        for (final call in message.toolCalls) call.id: call.name,
    };
    final results = <String, Map<String, Object?>>{};
    for (final message in after) {
      final name = names[message.toolCallId];
      if (message.role != ChatRole.tool || name == null) continue;
      final decoded = jsonDecode(message.content);
      if (decoded is Map) results[name] = decoded.cast<String, Object?>();
    }
    return results;
  }
}
