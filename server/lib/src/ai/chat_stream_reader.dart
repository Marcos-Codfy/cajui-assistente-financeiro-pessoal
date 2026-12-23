import 'dart:convert';

import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/tool_call.dart';

/// Junta os pedaços de uma resposta em streaming, no formato da OpenAI que a
/// DeepSeek segue (BL-138, 07/12/2026).
///
/// O texto chega em pedaços (`delta.content`), e cada pedaço sai na hora por
/// `onText`. O pedido de ferramenta também chega em pedaços — o nome num, os
/// argumentos espalhados em vários, presos pelo `index` —, e só vira
/// [ToolCall] no fim, inteiro. O custo vem no último pedaço, sem escolha
/// nenhuma, quando o pedido leva `stream_options.include_usage`.
final class ChatStreamReader {
  /// Cria o leitor, que entrega cada pedaço de texto a `onText`.
  new(this._onText, {this.model});

  /// O modelo a quem se perguntou.
  final String? model;

  final void Function(String text) _onText;
  final _content = StringBuffer();
  final _calls = <int, ({String id, String name, StringBuffer arguments})>{};
  int _promptTokens = 0;
  int _completionTokens = 0;
  int? _cachedTokens;

  /// Corre desde o pedido: o leitor nasce antes de a pergunta sair.
  final _watch = Stopwatch()..start();
  Duration? _firstByte;
  bool _truncated = false;
  bool _done = false;

  /// Lê uma linha do fluxo. Linha que não é `data:` (comentário, linha em
  /// branco entre eventos) é ignorada.
  void line(String raw) {
    if (!raw.startsWith('data:')) return;
    _firstByte ??= _watch.elapsed;
    final data = raw.substring(5).trim();
    if (data == '[DONE]') {
      _done = true;
      return;
    }
    chunk(ChatStreamReader.decode(data));
  }

  /// Lê um pedaço já decodificado.
  void chunk(Map<String, Object?> json) {
    if (json['usage'] case final Map<String, Object?> usage) {
      _promptTokens = usage['prompt_tokens'] as int? ?? _promptTokens;
      _completionTokens = usage['completion_tokens'] as int? ?? 0;
      _cachedTokens = usage['prompt_cache_hit_tokens'] as int?;
    }
    final choices = json['choices'] as List<Object?>? ?? const [];
    if (choices.isEmpty) return;
    final choice = choices.first! as Map<String, Object?>;
    if (choice['finish_reason'] == 'length') _truncated = true;
    final delta = choice['delta'] as Map<String, Object?>? ?? const {};
    if (delta['content'] case final String text when text.isNotEmpty) {
      _content.write(text);
      _onText(text);
    }
    for (final raw in delta['tool_calls'] as List<Object?>? ?? const []) {
      _call(raw! as Map<String, Object?>);
    }
  }

  void _call(Map<String, Object?> raw) {
    final index = raw['index'] as int? ?? 0;
    final function = raw['function'] as Map<String, Object?>? ?? const {};
    final known = _calls[index];
    final call = (
      id: known?.id ?? '${raw['id'] ?? ''}',
      name: known?.name ?? '${function['name'] ?? ''}',
      arguments: known?.arguments ?? StringBuffer(),
    );
    call.arguments.write(function['arguments'] as String? ?? '');
    _calls[index] = call;
  }

  /// A resposta inteira. Fluxo que acabou sem o `[DONE]` foi cortado no
  /// meio: é falha, como uma resposta que não chegou.
  ChatReply reply() {
    if (!_done) throw const ChatUnavailable();
    final indexes = _calls.keys.toList()..sort();
    return ChatReply(
      content: _content.toString(),
      toolCalls: [
        for (final index in indexes)
          ?ToolCall.tryParse({
            'id': _calls[index]!.id,
            'function': {
              'name': _calls[index]!.name,
              'arguments': _calls[index]!.arguments.toString(),
            },
          }),
      ],
      promptTokens: _promptTokens,
      completionTokens: _completionTokens,
      truncated: _truncated,
      model: model,
      cachedTokens: _cachedTokens,
      firstByte: _firstByte,
    );
  }

  /// [data] em JSON; o que não for objeto é falha do provedor.
  static Map<String, Object?> decode(String data) {
    try {
      final json = jsonDecode(data);
      if (json is Map<String, Object?>) return json;
    } on FormatException {
      // Pedaço que não é JSON cai na falha abaixo, como o que não é objeto.
    }
    throw const ChatUnavailable();
  }
}
