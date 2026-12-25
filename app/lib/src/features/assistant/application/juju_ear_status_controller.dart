import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_ear.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Acompanha o reconhecedor de fala: pergunta ao aparelho ao abrir e, enquanto
/// baixa, a cada segundo.
///
/// São minutos de download, e com a tela apagada alguns celulares congelam o
/// app e a conexão cai: enquanto baixa, a tela fica acesa.
class JujuEarStatusController extends Notifier<JujuVoiceStatus> {
  /// De quanto em quanto tempo pergunta durante o download.
  static const every = Duration(seconds: 1);

  Timer? _timer;
  bool _awake = false;

  @override
  JujuVoiceStatus build() {
    final screen = ref.read(voiceListenerProvider);
    ref.onDispose(() {
      _timer?.cancel();
      if (_awake) unawaited(screen.keepAwake(on: false));
    });
    unawaited(refresh());
    return JujuVoiceStatus.unsupported;
  }

  /// Pergunta de novo ao aparelho.
  Future<void> refresh() async {
    final status = await ref.read(jujuEarProvider).status();
    if (!ref.mounted) return;
    state = status;
    if (status.state == JujuVoiceState.downloading) {
      _timer ??= Timer.periodic(every, (_) => unawaited(refresh()));
      if (!_awake) unawaited(_keepAwake());
      return;
    }
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _keepAwake() {
    _awake = true;
    return ref.read(voiceListenerProvider).keepAwake(on: true);
  }

  /// Começa a baixar.
  Future<void> install() async {
    await ref.read(jujuEarProvider).install();
    if (ref.mounted) await refresh();
  }

  /// Apaga do aparelho.
  Future<void> remove() async {
    await ref.read(jujuEarProvider).remove();
    if (ref.mounted) await refresh();
  }
}

/// O reconhecedor de fala, para Ajustes e para a conversa por voz.
/// Descartado ao fechar a tela.
final NotifierProvider<JujuEarStatusController, JujuVoiceStatus>
jujuEarStatusProvider = NotifierProvider.autoDispose(
  JujuEarStatusController.new,
);
