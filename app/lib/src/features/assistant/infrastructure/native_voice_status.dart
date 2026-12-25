import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';

/// Lê o andamento de download que o lado nativo manda: o da voz da Juju e o
/// do reconhecedor de fala usam o mesmo formato.
abstract final class NativeVoiceStatus {
  /// O retrato em [raw]; sem ele, o aparelho não tem o recurso.
  static JujuVoiceStatus of(Map<Object?, Object?>? raw) {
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
}
