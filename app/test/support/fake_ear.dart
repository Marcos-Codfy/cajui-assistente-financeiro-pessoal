import 'dart:async';

import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';

/// O microfone de mentira: o teste diz o que ele "ouviu".
final class FakeEar implements VoiceListener {
  bool permission = true;
  bool awake = false;
  int listens = 0;
  int stops = 0;
  StreamController<HeardEvent>? _current;

  void say(HeardEvent event) => _current?.add(event);

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> askPermission() async => permission;

  @override
  Stream<HeardEvent> listen() {
    listens++;
    _current = StreamController<HeardEvent>();
    return _current!.stream;
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> keepAwake({required bool on}) async => awake = on;
}
