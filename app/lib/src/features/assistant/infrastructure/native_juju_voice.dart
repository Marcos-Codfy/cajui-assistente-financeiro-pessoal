import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:flutter/services.dart';

/// O endereço e os cabeçalhos para baixar um caminho do servidor da casa,
/// com a chave; `null` num aparelho sem chave (BL-144).
typedef VoiceDownloads =
    Future<({String url, Map<String, String> headers})?> Function(String path);

/// A voz da Juju no Android, pelo canal `app.cajui/juju-voice` (BL-135).
final class NativeJujuVoice implements JujuVoice {
  /// Cria a porta. O canal entra por parâmetro para o teste simular o lado
  /// nativo. O lado nativo avisa "falando" pelo mesmo canal. `downloads`
  /// diz de onde descem as vozes do servidor; `persona` é a voz gravada.
  new({
    this._channel = const MethodChannel('app.cajui/juju-voice'),
    this._downloads,
    this._persona = JujuPersona.standard,
  }) {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  final VoiceDownloads? _downloads;
  JujuPersona _persona;
  final _speaking = StreamController<bool>.broadcast();
  final _level = StreamController<double>.broadcast();
  final _sentence = StreamController<int>.broadcast();

  Future<Object?> _onCall(MethodCall call) async {
    switch ((call.method, call.arguments)) {
      case ('speaking', final bool on):
        _speaking.add(on);
      case ('level', final num level):
        _level.add(level.toDouble());
      case ('sentence', final int index):
        _sentence.add(index);
    }
    return null;
  }

  @override
  Stream<bool> get speaking => _speaking.stream;

  @override
  Stream<double> get level => _level.stream;

  @override
  Stream<int> get sentence => _sentence.stream;

  @override
  void choose(JujuPersona persona) => _persona = persona;

  Map<String, Object?> get _voice => {'voice': _persona.id};

  @override
  Future<JujuVoiceStatus> status() async {
    final raw = await _ask<Map<Object?, Object?>>('status', _voice);
    if (raw == null) return JujuVoiceStatus.unsupported;
    final progress = raw['progress'];
    final megabytes = raw['megabytes'];
    return JujuVoiceStatus(
      state: _state(raw['state']),
      progress: progress is int ? progress : 0,
      megabytes: megabytes is int ? megabytes : 0,
    );
  }

  static JujuVoiceState _state(Object? raw) => switch (raw) {
    'ready' => JujuVoiceState.ready,
    'downloading' => JujuVoiceState.downloading,
    'failed' => JujuVoiceState.failed,
    'absent' => JujuVoiceState.absent,
    _ => JujuVoiceState.unsupported,
  };

  @override
  Future<void> install() async {
    if (!_persona.fromServer) return await _ask<void>('install', _voice);
    // Voz treinada de uma pessoa: desce do servidor, com a chave. Sem
    // chave, o lado nativo nem tenta, e a linha fica em "baixar".
    final source = await _downloads?.call('/v1/voices/${_persona.id}');
    if (source == null) return;
    await _ask<void>('install', {
      ..._voice,
      'url': source.url,
      'headers': source.headers,
    });
  }

  @override
  Future<void> remove() => _ask<void>('remove', _voice);

  @override
  Future<void> speak(String text, {double speed = 1, bool open = false}) =>
      _ask<void>('speak', {
        ..._voice,
        'text': text,
        'speed': speed,
        'open': open,
      });

  @override
  Future<void> append(String text) => _ask<void>('append', {'text': text});

  @override
  Future<void> close() => _ask<void>('close');

  @override
  Future<void> warm() => _ask<void>('warm', _voice);

  @override
  Future<void> stop() => _ask<void>('stop');

  /// Voz que falha vira silêncio: a resposta continua na tela.
  Future<T?> _ask<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
