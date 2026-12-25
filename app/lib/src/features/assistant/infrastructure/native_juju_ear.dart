import 'package:cajui/src/features/assistant/application/juju_ear.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/infrastructure/native_voice_status.dart';
import 'package:flutter/services.dart';

/// O reconhecedor de fala no Android, pelo canal `app.cajui/juju-ear`.
final class NativeJujuEar implements JujuEar {
  /// Cria a porta. O canal entra por parâmetro para o teste simular o lado
  /// nativo.
  const new({this._channel = const MethodChannel('app.cajui/juju-ear')});

  final MethodChannel _channel;

  @override
  Future<JujuVoiceStatus> status() async =>
      NativeVoiceStatus.of(await _ask<Map<Object?, Object?>>('status'));

  @override
  Future<void> install() => _ask<void>('install');

  @override
  Future<void> remove() => _ask<void>('remove');

  /// Falha do lado nativo vira "não tem": a conversa usa o do celular.
  Future<T?> _ask<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
