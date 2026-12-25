import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O ouvido da conversa por voz: o reconhecedor do Cajui (ADR-036) ou, sem
/// ele baixado, o do aparelho. Os dois rodam por dentro do app, sem a janela
/// do ditado.
///
/// Diferente do ditado (`SpeechInput`), este pede a permissão de microfone:
/// é o preço de o orbe pulsar com a voz e de a frase chegar sem janela.
/// Continua sem gravar áudio: o que atravessa a porta é volume e texto.
abstract interface class VoiceListener {
  /// Se este aparelho tem reconhecedor. Sem ele, a conversa por voz não
  /// aparece.
  Future<bool> isAvailable();

  /// Pede o microfone, se ainda não foi dado. `true` se ficou dado.
  Future<bool> askPermission();

  /// Ouve uma frase. A sequência termina depois de [HeardFinal],
  /// [HeardNothing] ou [HeardFailed].
  Stream<HeardEvent> listen();

  /// Para de ouvir agora.
  Future<void> stop();

  /// Mantém a tela acesa enquanto [on].
  Future<void> keepAwake({required bool on});

  /// Liga ou desliga a escuta por cima da fala da Juju (BL-141): com ela
  /// ligada, alguém falando de verdade sai em [barged].
  Future<void> guard({required bool on});

  /// Alguém começou a falar por cima da Juju.
  Stream<void> get barged;
}

/// Onde não há ouvido: a web e os testes que não o trocam.
final class _Deaf implements VoiceListener {
  const new();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> askPermission() async => false;

  @override
  Stream<HeardEvent> listen() => Stream.value(const HeardFailed());

  @override
  Future<void> stop() async {}

  @override
  Future<void> keepAwake({required bool on}) async {}

  @override
  Future<void> guard({required bool on}) async {}

  @override
  Stream<void> get barged => const Stream.empty();
}

/// O ouvido da conversa por voz. A raiz do app põe o do Android.
final voiceListenerProvider = Provider<VoiceListener>((ref) => const _Deaf());
