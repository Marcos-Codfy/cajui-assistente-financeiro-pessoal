import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_talk_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_prefs.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Acompanha a voz da Juju para a linha de Ajustes (BL-135): pergunta ao
/// aparelho ao abrir e, enquanto baixa, a cada segundo — a barra anda sem
/// a pessoa ter de sair e voltar.
class JujuVoiceStatusController extends Notifier<JujuVoiceStatus> {
  /// De quanto em quanto tempo pergunta durante o download.
  static const every = Duration(seconds: 1);

  Timer? _timer;

  @override
  JujuVoiceStatus build() {
    ref.onDispose(() => _timer?.cancel());
    // A voz pode mudar sem a pessoa tocar em nada: no primeiro uso, a
    // escolha automática termina depois de a tela abrir. A linha segue a
    // voz da vez, senão mostra a situação da outra (09/12/2026).
    ref.listen(
      jujuVoicePrefsProvider.select((prefs) => prefs.persona),
      (_, _) => unawaited(refresh()),
    );
    unawaited(refresh());
    return JujuVoiceStatus.unsupported;
  }

  /// Pergunta de novo ao aparelho.
  Future<void> refresh() async {
    final status = await ref.read(jujuVoiceProvider).status();
    if (!ref.mounted) return;
    state = status;
    _follow(status.state == JujuVoiceState.downloading);
    // A conversa mostra o alto-falante assim que a voz fica pronta, e o
    // esconde quando ela é apagada.
    unawaited(ref.read(jujuTalkProvider.notifier).refresh());
  }

  /// Começa a baixar.
  Future<void> install() async {
    await ref.read(jujuVoiceProvider).install();
    await refresh();
  }

  /// Apaga a voz.
  Future<void> remove() async {
    await ref.read(jujuVoiceProvider).remove();
    await refresh();
  }

  void _follow(bool downloading) {
    if (!downloading) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(every, (_) => unawaited(refresh()));
  }
}

/// A voz da Juju, para a linha de Ajustes. Descartado ao fechar a tela.
final NotifierProvider<JujuVoiceStatusController, JujuVoiceStatus>
jujuVoiceStatusProvider = NotifierProvider.autoDispose(
  JujuVoiceStatusController.new,
);
