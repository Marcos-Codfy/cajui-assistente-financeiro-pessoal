import 'package:cajui/src/features/assistant/application/assistant_reply.dart';
import 'package:cajui/src/features/assistant/application/juju_speaks_controller.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fala a resposta da Juju, quando a pessoa ligou a voz e ela já está no
/// aparelho (BL-135). Falha de rede, erro e resposta vazia não são falados:
/// a mensagem de erro fica na tela, onde dá para tocar em "Tentar de novo".
class SpeakReply {
  /// Cria o caso de uso sobre os providers de [ref].
  const new(this.ref);

  /// De onde saem a voz e a escolha da pessoa.
  final Ref ref;

  /// Fala [reply], se for o caso.
  Future<void> call(AssistantReply reply) async {
    if (reply is! AssistantAnswered || !ref.read(jujuSpeaksProvider)) return;
    final voice = ref.read(jujuVoiceProvider);
    final status = await voice.status();
    if (status.state != JujuVoiceState.ready) return;
    final text = SpokenText.of(reply.text);
    if (text.isNotEmpty) await voice.speak(text);
  }
}

/// O caso de uso de falar a resposta.
final speakReplyProvider = Provider<SpeakReply>(SpeakReply.new);
