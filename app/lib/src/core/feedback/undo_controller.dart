import 'dart:async';

import 'package:cajui/src/core/feedback/undo_offer.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Guarda a última ação que dá para desfazer, pelo tempo de `undo`.
///
/// A ação já está gravada quando a oferta aparece: fechar o app no meio não
/// perde nada. Só a última vale; as anteriores continuam feitas.
class UndoController extends Notifier<UndoOffer?> {
  Timer? _timer;

  @override
  UndoOffer? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  /// Mostra [message] com o botão Desfazer.
  void offer(String message, Future<void> Function() undo) {
    _timer?.cancel();
    _timer = Timer(CajuiDurations.undo, dismiss);
    state = UndoOffer(message: message, undo: undo);
  }

  /// Desfaz o que está à vista.
  Future<void> undo() async {
    final current = state;
    dismiss();
    await current?.undo();
  }

  /// Tira o aviso sem desfazer nada.
  void dismiss() {
    _timer?.cancel();
    state = null;
  }
}

/// A oferta de desfazer à vista; nula quando não há.
final undoProvider = NotifierProvider<UndoController, UndoOffer?>(
  UndoController.new,
);
