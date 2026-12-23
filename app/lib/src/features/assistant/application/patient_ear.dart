import 'dart:async';

import 'package:cajui/src/features/assistant/application/heard_event.dart';
import 'package:cajui/src/features/assistant/application/voice_listener.dart';

/// A escuta que perdoa o primeiro tropeço: o reconhecedor ocupado ou uma
/// falha de rede de um instante fazem ouvir de novo sozinho, uma vez. Só a
/// segunda falha seguida chega a quem ouve.
final class PatientEar {
  /// Cria a escuta sobre o microfone dado; cada acontecimento vai para
  /// quem a criou.
  new(this._listener, this._onHeard);

  final VoiceListener _listener;
  final void Function(HeardEvent event) _onHeard;
  StreamSubscription<HeardEvent>? _hearing;
  Timer? _retry;
  bool _forgiven = false;

  /// O respiro antes de tentar de novo: o reconhecedor que acabou de falhar
  /// ainda está soltando o microfone.
  static const retryAfter = Duration(milliseconds: 250);

  /// Começa a ouvir uma frase, no lugar da escuta anterior.
  void listen() {
    _drop();
    _hearing = _listener.listen().listen(_onEvent);
  }

  /// Para de ouvir.
  Future<void> stop() async {
    _drop();
    await _listener.stop();
  }

  void _drop() {
    _retry?.cancel();
    _retry = null;
    unawaited(_hearing?.cancel());
    _hearing = null;
  }

  void _onEvent(HeardEvent event) {
    if (event is HeardFailed && !_forgiven) {
      _forgiven = true;
      _retry = Timer(retryAfter, listen);
      return;
    }
    // Volume não prova que o reconhecedor voltou a entender; o resto, sim.
    if (event is! HeardLevel) _forgiven = false;
    _onHeard(event);
  }
}
