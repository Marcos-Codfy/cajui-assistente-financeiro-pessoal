import 'dart:async';

import 'package:server/src/assistant/ask_cancellation.dart';
import 'package:server/src/assistant/assistant_action.dart';
import 'package:server/src/assistant/assistant_service.dart';

/// As perguntas de agora há pouco, por aparelho e identificador.
///
/// A resposta que se perde na rede fazia a pessoa perguntar de novo, e a
/// mesma frase lançava duas vezes. Com o identificador, a repetição recebe o
/// mesmo resultado, sem a IA nem as ferramentas rodarem outra vez; se a
/// primeira ainda está no ar, a segunda espera por ela.
///
/// Vive em memória, por poucos minutos: é o tempo de uma nova tentativa.
final class AskRegistry {
  /// Cria o registro. [now] existe para o teste controlar o relógio.
  new({this.keepFor = const Duration(minutes: 5), DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Por quanto tempo um resultado fica guardado.
  final Duration keepFor;

  final DateTime Function() _now;
  final Map<String, ({AskCancellation stop, Future<AssistantOutcome> done})>
  _running = {};
  final Map<String, ({AssistantOutcome outcome, DateTime at})> _kept = {};

  static const AssistantOutcome _cancelled = (
    answer: null,
    error: null,
    retryAfterSeconds: null,
  );

  /// Responde a pergunta [key] com [ask], ou com o que ela já rendeu. Sem
  /// [key] — o app de antes —, pergunta sempre.
  Future<AssistantOutcome> run(
    String? key,
    AskCancellation cancellation,
    Future<AssistantOutcome> Function() ask,
  ) async {
    if (key == null) return await ask();
    _forgetOld();
    // Em laço: várias repetições podem estar esperando a mesma pergunta, e
    // só uma delas pode refazê-la se a primeira não rendeu nada.
    for (var first = _running[key]; first != null; first = _running[key]) {
      await first.done;
    }
    if (_kept[key] case final known?) return known.outcome;
    final done = Completer<AssistantOutcome>();
    _running[key] = (stop: cancellation, done: done.future);
    var outcome = _cancelled;
    try {
      return outcome = await ask();
    } finally {
      _running.remove(key);
      if (_isWorthKeeping(outcome)) {
        _kept[key] = (outcome: outcome, at: _now());
      }
      done.complete(outcome);
    }
  }

  /// Para a pergunta [key] e diz o que ela já tinha gravado, para o app
  /// oferecer o Desfazer. Pedido de parar que chega antes da pergunta vale
  /// para ela também.
  Future<List<AssistantAction>> stop(String key) async {
    _forgetOld();
    // Fica marcada como parada antes de tudo: uma repetição que estivesse
    // esperando por ela não pode refazer o que a pessoa mandou parar.
    final known = _kept[key] ??= (outcome: _cancelled, at: _now());
    final running = _running[key];
    if (running == null) return known.outcome.answer?.actions ?? const [];
    running.stop.cancel();
    return (await running.done).answer?.actions ?? const [];
  }

  /// Só fica o que responde de verdade ou o que gravou alguma coisa. Erro e
  /// "tente de novo" não ficam: repetir é justamente o que se espera.
  static bool _isWorthKeeping(AssistantOutcome outcome) {
    final answer = outcome.answer;
    if (answer == null) return false;
    return !answer.isFallback || answer.actions.isNotEmpty;
  }

  void _forgetOld() {
    final now = _now();
    _kept.removeWhere((_, known) => now.difference(known.at) >= keepFor);
  }
}
