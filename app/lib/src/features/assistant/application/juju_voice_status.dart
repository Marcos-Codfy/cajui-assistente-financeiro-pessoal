import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:meta/meta.dart';

/// O retrato da voz da Juju num instante (BL-135).
@immutable
final class JujuVoiceStatus {
  /// Cria o retrato.
  const new({required this.state, this.progress = 0, this.megabytes = 0});

  /// O aparelho que não fala.
  static const unsupported = JujuVoiceStatus(state: JujuVoiceState.unsupported);

  /// Em que pé está.
  final JujuVoiceState state;

  /// O andamento do download, de 0 a 100.
  final int progress;

  /// O tamanho do download, para dizer antes de baixar.
  final int megabytes;
}
