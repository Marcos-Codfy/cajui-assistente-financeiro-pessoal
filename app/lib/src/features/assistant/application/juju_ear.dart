import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O reconhecedor de fala do próprio Cajui (24/12/2026).
///
/// O que vem no celular muda de um aparelho para outro, e no Poco não
/// respondia. Este é baixado uma vez, roda sem internet e é igual em todos.
/// Aqui só se sabe se ele está no aparelho; quem ouve é o `VoiceListener`.
///
/// O andamento é o mesmo retrato do download da voz da Juju.
abstract interface class JujuEar {
  /// Em que pé está.
  Future<JujuVoiceStatus> status();

  /// Começa a baixar; o andamento sai em [status].
  Future<void> install();

  /// Apaga do aparelho; a conversa volta a usar o do celular.
  Future<void> remove();
}

/// O reconhecedor. A raiz do app liga o do Android.
final jujuEarProvider = Provider<JujuEar>((ref) => const _None());

/// Onde ele não roda: a web, os testes e o celular sem memória para ele.
final class _None implements JujuEar {
  const new();

  @override
  Future<JujuVoiceStatus> status() async => JujuVoiceStatus.unsupported;

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}
}
