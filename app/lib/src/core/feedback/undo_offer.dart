import 'package:meta/meta.dart';

/// Uma ação que acabou de acontecer e ainda dá para desfazer.
@immutable
final class UndoOffer {
  /// Cria a oferta com o texto [message] e o caminho de volta [undo].
  const new({required this.message, required this.undo});

  /// O que aconteceu, em palavras: "Energia paga".
  final String message;

  /// Desfaz a ação.
  final Future<void> Function() undo;
}
