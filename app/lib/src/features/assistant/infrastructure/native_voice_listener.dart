import 'dart:async';

import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:flutter/services.dart';

/// O reconhecedor do Android por dentro do app, pelo canal
/// `app.cajui/voice-live` (`LiveVoiceChannel.kt`).
final class NativeVoiceListener implements VoiceListener {
  /// Cria a porta e passa a ouvir o que o lado nativo manda.
  new({this._channel = const MethodChannel('app.cajui/voice-live')}) {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  StreamController<HeardEvent>? _current;
  final _barged = StreamController<void>.broadcast();

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'barge') return _barged.add(null);
    if (call.method != 'heard') return;
    final event = decode(call.arguments);
    final sink = _current;
    if (event == null || sink == null) return;
    sink.add(event);
    if (event is HeardFinal || event is HeardNothing || event is HeardFailed) {
      _current = null;
      await sink.close();
    }
  }

  /// O que o lado nativo manda, como acontecimento; `null` se não se
  /// entende.
  static HeardEvent? decode(Object? raw) {
    if (raw is! Map) return null;
    final value = raw['value'];
    return switch (raw['type']) {
      'level' when value is num => HeardLevel(value.toDouble()),
      'partial' when value is String => HeardPartial(value),
      'final' when value is String => HeardFinal(value),
      'nothing' => const HeardNothing(),
      'failed' => const HeardFailed(),
      _ => null,
    };
  }

  @override
  Future<bool> isAvailable() async => await _ask<bool>('isAvailable') ?? false;

  @override
  Future<bool> askPermission() async =>
      await _ask<bool>('askPermission') ?? false;

  @override
  Stream<HeardEvent> listen() {
    unawaited(_current?.close());
    final events = StreamController<HeardEvent>();
    _current = events;
    unawaited(_ask<void>('listen'));
    return events.stream;
  }

  @override
  Future<void> stop() async {
    final events = _current;
    _current = null;
    await _ask<void>('stop');
    await events?.close();
  }

  @override
  Future<void> keepAwake({required bool on}) =>
      _ask<void>('keepAwake', {'on': on});

  @override
  Future<void> guard({required bool on}) => _ask<void>('guard', {'on': on});

  @override
  Stream<void> get barged => _barged.stream;

  /// Falha do lado nativo vira "não deu": a conversa segue na tela.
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
