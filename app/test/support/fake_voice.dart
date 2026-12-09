import 'dart:async';

import 'package:cajui/src/features/assistant/application/juju_persona.dart';
import 'package:cajui/src/features/assistant/application/juju_voice.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_state.dart';
import 'package:cajui/src/features/assistant/application/juju_voice_status.dart';

/// A voz de mentira: anota o que falaria e avisa quando "termina".
final class FakeVoice implements JujuVoice {
  final spoken = <String>[];

  /// As frases que entraram numa fala já aberta.
  final appended = <String>[];

  /// Se a fala aberta foi fechada, e quantas vezes.
  int closes = 0;

  /// Se a última fala começou aberta, esperando mais frases.
  bool opened = false;
  int stops = 0;
  final _events = StreamController<bool>.broadcast();

  void finish() => _events.add(false);

  /// A voz escolhida por último (BL-144).
  JujuPersona persona = JujuPersona.standard;

  @override
  void choose(JujuPersona persona) => this.persona = persona;

  @override
  Future<JujuVoiceStatus> status() async => JujuVoiceStatus(
    state: states[persona] ?? state,
    progress: 100,
    megabytes: 132,
  );

  /// Em que pé está a voz no aparelho de mentira.
  JujuVoiceState state = JujuVoiceState.ready;

  /// A situação de cada voz, quando o teste quer vozes diferentes: a resposta
  /// vem pela voz escolhida no momento da pergunta, como no aparelho.
  final states = <JujuPersona, JujuVoiceState>{};

  @override
  Future<void> install() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<void> speak(String text, {double speed = 1, bool open = false}) async {
    spoken.add(text);
    opened = open;
    _events.add(true);
  }

  @override
  Future<void> append(String text) async => appended.add(text);

  @override
  Future<void> close() async => closes++;

  @override
  Future<void> warm() async {}

  @override
  Future<void> stop() async {
    stops++;
    _events.add(false);
  }

  @override
  Stream<bool> get speaking => _events.stream;

  /// O volume da voz e a frase da vez, que o teste manda.
  final levels = StreamController<double>.broadcast();
  final sentences = StreamController<int>.broadcast();

  @override
  Stream<double> get level => levels.stream;

  @override
  Stream<int> get sentence => sentences.stream;
}
