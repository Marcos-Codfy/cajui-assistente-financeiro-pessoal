import 'dart:async';

import 'package:cajui/src/features/assistant/application/assistant_question.dart';

/// A vez de uma pergunta, do envio à resposta.
///
/// Parada, a vez vence: o que ainda chegar dela é ignorado, e a pergunta
/// seguinte não espera por ela.
final class AssistantTurn {
  /// Começa a vez de [question], a de número [index] da conversa.
  new(this.question, {required this.index});

  /// O que foi perguntado.
  final AssistantQuestion question;

  /// O lugar da troca na conversa.
  final int index;

  final _stop = Completer<void>();

  /// Se o pedido já saiu para o servidor.
  bool wasSent = false;

  /// Se a pessoa mandou parar.
  bool get isStopped => _stop.isCompleted;

  /// Completa quando a pessoa manda parar: é o que fecha a conexão.
  Future<void> get stopped => _stop.future;

  /// Encerra a vez.
  void stop() {
    if (!isStopped) _stop.complete();
  }
}
