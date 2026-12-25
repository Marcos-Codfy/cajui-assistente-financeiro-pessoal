import 'dart:convert';
import 'dart:io';

import 'package:meta/meta.dart';
import 'package:server/src/ai/ai_models.dart';
import 'package:server/src/ai/chat_client.dart';
import 'package:server/src/ai/chat_message.dart';
import 'package:server/src/ai/chat_reply.dart';
import 'package:server/src/ai/chat_stream_reader.dart';
import 'package:server/src/ai/chat_tool.dart';
import 'package:server/src/ai/chat_unavailable.dart';
import 'package:server/src/ai/tool_call.dart';

/// O adaptador da DeepSeek (ADR-010).
///
/// A chave da API existe **só aqui**, no servidor, e chega por arquivo de
/// credencial — nunca por variável de ambiente, nunca no app, nunca no
/// repositório (RNF-SEC-11 · T-27). Nada do que trafega é registrado: nem o
/// pedido, nem a resposta, nem a chave.
final class DeepSeekChatClient extends ChatClient {
  /// Cria o cliente com a chave da API, já lida da credencial. [endpoint]
  /// existe para o teste apontar para um provedor de mentira.
  new({
    required this._apiKey,
    this.models = const AiModels(),
    HttpClient? httpClient,
    @visibleForTesting Uri? endpoint,
  }) : _http = httpClient ?? HttpClient(),
       _endpoint = endpoint ?? _official {
    _http
      ..connectionTimeout = const Duration(seconds: 5)
      // Entre uma fala e outra passam mais que os 15 s do padrão, e abrir a
      // conexão segura de novo custa uns 70 ms em cada pergunta.
      ..idleTimeout = const Duration(minutes: 1);
  }

  /// O nome da credencial que o systemd entrega ao serviço.
  static const credentialName = 'cajui-deepseek-key';

  /// Que modelo atende cada uso.
  final AiModels models;

  static final Uri _official = Uri.https(
    'api.deepseek.com',
    '/chat/completions',
  );

  static const _breather = Duration(milliseconds: 700);

  final Uri _endpoint;

  final String _apiKey;
  final HttpClient _http;

  /// Saída em JSON, temperatura zero, teto de tokens e **sem o modo de
  /// raciocínio**: a tarefa é escolher numa lista, e o modo padrão gastaria
  /// tokens e tempo contra o prazo de 8 s. Sem ferramentas: classificar não
  /// executa nada (RN-776).
  @override
  Future<ChatReply> complete({
    required String system,
    required String user,
    required int maxTokens,
  }) => _send({
    'model': models.extract,
    'messages': [
      {'role': 'system', 'content': system},
      {'role': 'user', 'content': user},
    ],
    'response_format': {'type': 'json_object'},
    'thinking': {'type': 'disabled'},
    'temperature': 0,
    'max_tokens': maxTokens,
  });

  /// A conversa inteira vai a cada chamada — o provedor reaproveita o
  /// prefixo —, e as ferramentas vão descritas junto. Um pouco de
  /// temperatura para redigir; nenhuma para ler um comprovante, que é
  /// pergunta de resposta certa, em JSON.
  @override
  Future<ChatReply> converse({
    required List<ChatMessage> messages,
    required int maxTokens,
    List<ChatTool> tools = const [],
    bool json = false,
  }) => _send({
    'model': models.forTalk(hasImages: _hasImages(messages)),
    'messages': [for (final message in messages) message.toJson()],
    if (tools.isNotEmpty) 'tools': [for (final tool in tools) tool.toJson()],
    if (json) 'response_format': {'type': 'json_object'},
    'thinking': {'type': 'disabled'},
    'temperature': json ? 0 : 0.3,
    'max_tokens': maxTokens,
  });

  static bool _hasImages(List<ChatMessage> messages) =>
      messages.any((message) => message.images.isNotEmpty);

  Map<String, Object?> _streamBody(
    List<ChatMessage> messages,
    List<ChatTool> tools,
    int maxTokens, {
    required bool quick,
  }) => {
    'model': models.forTalk(hasImages: _hasImages(messages), quick: quick),
    'messages': [for (final message in messages) message.toJson()],
    if (tools.isNotEmpty) 'tools': [for (final tool in tools) tool.toJson()],
    'thinking': {'type': 'disabled'},
    'temperature': 0.3,
    'max_tokens': maxTokens,
    'stream': true,
    'stream_options': {'include_usage': true},
  };

  /// A mesma conversa de [converse], aos pedaços (BL-138): o provedor
  /// manda eventos `data:` linha a linha, e cada pedaço de texto sai em
  /// [onText] assim que chega.
  @override
  Future<ChatReply> converseStreaming({
    required List<ChatMessage> messages,
    required int maxTokens,
    required void Function(String text) onText,
    List<ChatTool> tools = const [],
    bool quick = false,
  }) async {
    final body = _streamBody(messages, tools, maxTokens, quick: quick);
    final reader = ChatStreamReader(onText, model: '${body['model']}');
    final response = await _open(body);
    try {
      await response
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .forEach(reader.line);
    } on ChatUnavailable {
      rethrow;
    } on Object {
      // Conexão caída no meio, pedaço que não se lê: a resposta não veio.
      throw const ChatUnavailable();
    }
    return reader.reply();
  }

  Future<ChatReply> _send(Map<String, Object?> body) async {
    final watch = Stopwatch()..start();
    final response = await _open(body);
    final firstByte = watch.elapsed;
    return replyOf(
      await response.transform(utf8.decoder).join(),
      model: '${body['model']}',
      firstByte: firstByte,
    );
  }

  /// Provedor cheio passa em um instante: tenta de novo uma vez, em vez de
  /// a pessoa ler que a IA está fora do ar. Quando ele pede uma espera, ou
  /// recusa outra vez, a falha segue.
  Future<HttpClientResponse> _open(Map<String, Object?> body) async {
    try {
      return await _attempt(body);
    } on ChatUnavailable catch (failure) {
      final isBusy =
          failure.status == HttpStatus.tooManyRequests ||
          failure.status == HttpStatus.serviceUnavailable;
      if (!isBusy || failure.retryAfterSeconds != null) rethrow;
      await Future<void>.delayed(_breather);
      return await _attempt(body);
    }
  }

  /// Abre o pedido e devolve a resposta já conferida: qualquer coisa que não
  /// seja 200 vira [ChatUnavailable], com a espera que o provedor pediu.
  Future<HttpClientResponse> _attempt(Map<String, Object?> body) async {
    final HttpClientResponse response;
    try {
      final request = await _http.postUrl(_endpoint);
      // Redirecionamento não é seguido: a chave não vai para onde o servidor
      // mandar (ASVS 15.3.2).
      request
        ..followRedirects = false
        ..headers.contentType = ContentType.json
        ..headers.set(HttpHeaders.authorizationHeader, 'Bearer $_apiKey')
        ..write(jsonEncode(body));
      response = await request.close();
    } on IOException {
      throw const ChatUnavailable();
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      // Só o número: o corpo pode repetir o pedido, e o pedido tem o
      // comprovante. É o que diz no registro por que a IA não ajudou.
      stderr.writeln('IA: o provedor respondeu HTTP ${response.statusCode}');
      final wait = int.tryParse(response.headers.value('retry-after') ?? '');
      throw ChatUnavailable(
        retryAfterSeconds: wait,
        status: response.statusCode,
      );
    }
    return response;
  }

  /// A resposta do provedor em [body]. Com ferramentas pedidas o texto
  /// costuma vir nulo: vale vazio, e quem lê olha os pedidos.
  /// `finish_reason` "length" diz que a resposta foi cortada pelo teto de
  /// tokens (RN-1103).
  @visibleForTesting
  static ChatReply replyOf(String body, {String? model, Duration? firstByte}) {
    try {
      final json = jsonDecode(body) as Map<String, Object?>;
      final choices = json['choices']! as List<Object?>;
      final choice = choices.first! as Map<String, Object?>;
      final message = choice['message']! as Map<String, Object?>;
      final usage = json['usage']! as Map<String, Object?>;
      return ChatReply(
        content: '${message['content'] ?? ''}',
        toolCalls: [
          for (final raw in message['tool_calls'] as List<Object?>? ?? const [])
            ?ToolCall.tryParse(raw),
        ],
        promptTokens: usage['prompt_tokens']! as int,
        completionTokens: usage['completion_tokens']! as int,
        truncated: choice['finish_reason'] == 'length',
        model: model,
        cachedTokens: usage['prompt_cache_hit_tokens'] as int?,
        firstByte: firstByte,
      );
    } on Object {
      throw const ChatUnavailable();
    }
  }
}
