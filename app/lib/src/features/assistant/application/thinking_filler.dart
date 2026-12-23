import 'dart:async';

/// A reação curta de quem ouviu e está pensando: se a primeira frase da
/// resposta demora, a Juju diz "Deixa eu ver." em vez de ficar muda.
///
/// Só na conversa por voz, e nunca vai para o histórico: não é resposta.
final class ThinkingFiller {
  /// Quanto se espera pela primeira frase antes de reagir.
  static const patience = Duration(milliseconds: 700);

  /// O que ela diz, uma de cada vez.
  static const phrases = ['Deixa eu ver.', 'Um instante.'];

  Timer? _timer;
  int _next = 0;

  /// Daqui a pouco, chama [say] com a frase da vez, a não ser que [cancel]
  /// venha antes. A frase só passa adiante quando é usada.
  void arm(void Function(String phrase) say) {
    cancel();
    _timer = Timer(patience, () => say(phrases[_next++ % phrases.length]));
  }

  /// A resposta chegou, ou a vez mudou: não precisa mais reagir.
  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
