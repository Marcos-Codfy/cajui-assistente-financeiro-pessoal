import 'dart:async';

import 'package:server/src/assistant/ask_cancelled.dart';

/// O pedido de parar uma pergunta: o botão Parar do app, ou o aparelho que
/// desligou no meio da resposta.
///
/// Quem responde confere antes de cada ida à IA e antes de cada ferramenta.
/// O que já foi gravado continua gravado: parar é não fazer mais nada, e não
/// desfazer.
final class AskCancellation {
  final _cancelled = Completer<void>();

  /// Se alguém já mandou parar.
  bool get isCancelled => _cancelled.isCompleted;

  /// Manda parar. Repetir não faz diferença.
  void cancel() {
    if (!isCancelled) _cancelled.complete();
  }

  /// Lança [AskCancelled] se já mandaram parar.
  void check() {
    if (isCancelled) throw const AskCancelled();
  }

  /// Espera [work], ou lança [AskCancelled] assim que mandarem parar. O que
  /// estava no ar termina sozinho, sem ninguém esperando.
  Future<T> race<T>(Future<T> work) => Future.any([
    work,
    _cancelled.future.then((_) => throw const AskCancelled()),
  ]);
}
