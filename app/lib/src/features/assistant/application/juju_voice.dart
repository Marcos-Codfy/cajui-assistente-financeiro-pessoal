import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Juju falando as respostas (BL-135).
///
/// É uma porta porque quem fala é o aparelho: o modelo Kokoro roda no
/// Android, sem internet, depois de baixado uma vez. Na web e nos testes,
/// a Juju não fala.
abstract interface class JujuVoice {
  /// Troca de quem é a voz (BL-144). Vale para tudo daqui em diante:
  /// [status], [install], [remove] e as falas passam a ser dessa voz.
  void choose(JujuPersona persona);

  /// Em que pé está a voz escolhida.
  Future<JujuVoiceStatus> status();

  /// Começa a baixar a voz; o andamento sai em [status].
  Future<void> install();

  /// Apaga a voz do aparelho.
  Future<void> remove();

  /// Fala [text], já escrito para a voz (`SpokenText`), na velocidade
  /// [speed] (1 é a normal). Com [open], a fala fica esperando mais frases
  /// por [append], até [close]: a resposta ainda está chegando (BL-138).
  Future<void> speak(String text, {double speed = 1, bool open = false});

  /// Mais uma frase no fim da fala aberta.
  Future<void> append(String text);

  /// A fala aberta não recebe mais frases e termina no que já tem.
  Future<void> close();

  /// Deixa a voz carregada, para a primeira resposta sair sem espera.
  Future<void> warm();

  /// Para de falar.
  Future<void> stop();

  /// `true` quando a Juju começa a falar e `false` quando termina ou é
  /// calada: é o que acende o "falando" na tela.
  Stream<bool> get speaking;

  /// O volume da voz dela saindo agora, de 0 a 1: o orbe pulsa com ele
  /// (BL-143).
  Stream<double> get level;

  /// Começou a tocar o texto de número tal da fala, contando do zero: na
  /// fala aos pedaços, cada frase é um texto, e a legenda acompanha.
  Stream<int> get sentence;
}

/// A voz. A raiz do app liga a do Android; sem ligação, a Juju não fala.
final jujuVoiceProvider = Provider<JujuVoice>((ref) => const _Mute());

final class _Mute implements JujuVoice {
  const new();

  @override
  void choose(JujuPersona persona) {}

  @override
  Future<JujuVoiceStatus> status() async => JujuVoiceStatus.unsupported;

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<void> speak(
    String text, {
    double speed = 1,
    bool open = false,
  }) async {}

  @override
  Future<void> append(String text) async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> warm() async {}

  @override
  Future<void> stop() async {}

  @override
  Stream<bool> get speaking => const Stream.empty();

  @override
  Stream<double> get level => const Stream.empty();

  @override
  Stream<int> get sentence => const Stream.empty();
}
