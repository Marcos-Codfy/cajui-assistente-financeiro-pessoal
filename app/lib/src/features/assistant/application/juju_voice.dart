import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Juju falando as respostas (BL-135).
///
/// É uma porta porque quem fala é o aparelho: o modelo Kokoro roda no
/// Android, sem internet, depois de baixado uma vez. Na web e nos testes,
/// a Juju não fala.
abstract interface class JujuVoice {
  /// Em que pé está a voz.
  Future<JujuVoiceStatus> status();

  /// Começa a baixar a voz; o andamento sai em [status].
  Future<void> install();

  /// Apaga a voz do aparelho.
  Future<void> remove();

  /// Fala [text], já escrito para a voz (`SpokenText`).
  Future<void> speak(String text);

  /// Para de falar.
  Future<void> stop();
}

/// A voz. A raiz do app liga a do Android; sem ligação, a Juju não fala.
final jujuVoiceProvider = Provider<JujuVoice>((ref) => const _Mute());

final class _Mute implements JujuVoice {
  const new();

  @override
  Future<JujuVoiceStatus> status() async => JujuVoiceStatus.unsupported;

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}
