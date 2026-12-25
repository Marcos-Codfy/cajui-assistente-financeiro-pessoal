import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_role.dart';
import 'package:server/src/ai/tool_call.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/talk_turn.dart';

/// Escreve e lê a conversa guardada (RN-1176).
///
/// A leitura confere tudo de novo: o arquivo pode vir de outra versão do
/// servidor. O que não tem a forma esperada lança [FormatException], e quem
/// lê descarta o arquivo inteiro.
abstract final class TalkCodec {
  static const _version = 1;

  /// O teto de cada texto na leitura, com folga sobre o que o servidor
  /// escreve.
  static const maxText = 4000;

  /// As conversas [bySession] em JSON.
  static Map<String, Object?> encode(Map<String, List<TalkTurn>> bySession) => {
    'versao': _version,
    'conversas': {
      for (final MapEntry(key: id, value: turns) in bySession.entries)
        id: [for (final turn in turns) _turn(turn)],
    },
  };

  static Map<String, Object?> _turn(TalkTurn turn) => {
    'em': turn.at.toUtc().toIso8601String(),
    'pergunta': turn.question,
    'resposta': turn.answer,
    'gravado': [for (final message in turn.written) message.toJson()],
    'acoes': [for (final action in turn.actions) action.toJson()],
  };

  /// As conversas de [json].
  static Map<String, List<TalkTurn>> decode(Map<String, Object?> json) {
    final talks = json['conversas'];
    if (json['versao'] != _version || talks is! Map) {
      throw const FormatException('conversa guardada');
    }
    return {
      for (final MapEntry(key: id, value: turns) in talks.entries)
        _text(id): [for (final turn in _list(turns)) _readTurn(_map(turn))],
    };
  }

  static TalkTurn _readTurn(Map<Object?, Object?> json) => (
    question: _text(json['pergunta']),
    answer: _text(json['resposta']),
    at: DateTime.parse(_text(json['em'])),
    written: [
      for (final message in _list(json['gravado'])) _message(_map(message)),
    ],
    // O arquivo de antes da RN-1178 não tem as ações, e a conversa dele vale.
    actions: [
      for (final action in _list(json['acoes'] ?? const <Object?>[]))
        _action(_map(action)),
    ],
  );

  /// Só os dois papéis que o servidor guarda: uma instrução de sistema num
  /// arquivo não pode virar instrução para a IA.
  static ChatMessage _message(Map<Object?, Object?> json) {
    final content = _text(json['content']);
    final role = json['role'];
    if (role == ChatRole.tool.name) {
      return ChatMessage.tool(content, toolCallId: _text(json['tool_call_id']));
    }
    if (role != ChatRole.assistant.name) {
      throw const FormatException('papel da mensagem guardada');
    }
    return ChatMessage.assistant(
      content,
      toolCalls: [
        for (final call in _list(json['tool_calls'] ?? const <Object?>[]))
          ToolCall.tryParse(call) ??
              (throw const FormatException('pedido guardado')),
      ],
    );
  }

  /// A ação guardada. A dívida abatida não volta: ela só serve ao Desfazer do
  /// app, que não lê este arquivo.
  static AssistantAction _action(Map<Object?, Object?> json) {
    final cents = json['amountCents'];
    if (cents is! int) throw const FormatException('ação guardada');
    return AssistantAction.told(
      kind: _text(json['kind']),
      id: _text(json['id']),
      label: _text(json['label']),
      amountCents: cents,
    );
  }

  static String _text(Object? raw) => raw is String && raw.length <= maxText
      ? raw
      : throw const FormatException('texto da conversa guardada');

  static List<Object?> _list(Object? raw) =>
      raw is List ? raw : throw const FormatException('lista guardada');

  static Map<Object?, Object?> _map(Object? raw) =>
      raw is Map ? raw : throw const FormatException('objeto guardado');
}
